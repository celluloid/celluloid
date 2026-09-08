module Celluloid
  extend Forwardable
  def_delegators :actor_system, :[], :[]=

  class Actor
    # A self-contained runtime for actors: owns a thread group, a registry of
    # named actors, and the default supervision tree. Celluloid.actor_system
    # is the default instance, but additional systems can be created and used
    # via System#within for testing or isolation.
    class System
      extend Forwardable
      def_delegators :@registry, :[], :get, :[]=, :set, :delete

      ROOT_SERVICES = [
        {
          as: :notifications_fanout,
          type: Celluloid::Notifications::Fanout
        },
        {
          as: :public_services,
          type: Celluloid::Supervision::Service::Public,
          accessors: [:services],
          supervise: []
        }
      ].freeze

      attr_reader :registry, :group

      # the root of the supervisor tree is established at supervision/root

      # The deployed root supervision tree (nil until #start is called)
      def root_services
        @tree
      end

      # The configuration used to deploy the root supervision tree
      def root_configuration
        @root
      end

      # Create a new, unstarted actor system with its own thread group and registry
      def initialize
        @tree = nil
        @group = Celluloid.group_class.new
        @registry = Internals::Registry.new
        @root = ROOT_SERVICES
      end

      # Launch default services
      def start
        within do
          @root = Supervision::Service::Root.define
          @tree = root_configuration.deploy
        end
        true
      end

      # Run the given block with this system as the current thread's actor system
      def within
        old = Thread.current[:celluloid_actor_system]
        Thread.current[:celluloid_actor_system] = self
        yield
      ensure
        Thread.current[:celluloid_actor_system] = old
      end

      # Obtain a thread from this system's group, associated with this system
      def get_thread
        @group.get do
          Thread.current[:celluloid_actor_system] = self
          yield
        end
      end

      # A snapshot of every actor's call stack in this system
      def stack_dump
        Internals::Stack::Dump.new(@group)
      end

      # A condensed, one-line-per-actor summary of every actor's call stack
      def stack_summary
        Internals::Stack::Summary.new(@group)
      end

      # The names of every actor registered in this system
      def registered
        @registry.names
      end

      # Remove every entry from this system's registry
      def clear_registry
        @registry.clear
      end

      # Obtain every running actor's proxy in this system
      def running
        actors = []
        @group.each do |t|
          next unless t.role == :actor
          actor = t.actor

          # NOTE: - these are in separate statements, since on JRuby t.actor may
          # become nil befor .behavior_proxy() is called
          next unless actor
          next unless actor.respond_to?(:behavior_proxy)
          proxy = actor.behavior_proxy
          actors << proxy
        end
        actors
      end

      # Is this system's thread group still active?
      def running?
        @group.active?
      end

      # Shut down all running actors
      def shutdown
        actors = running
        Timeout.timeout(shutdown_timeout) do
          Internals::Logger.debug "Terminating #{actors.size} #{actors.size > 1 ? 'actors' : 'actor'}..." unless actors.empty?

          # Actors cannot self-terminate, you must do it for them
          actors.each do |actor|
            begin
              actor.terminate!
            rescue DeadActorError
            end

            begin
              Actor.join(actor)
            rescue DeadActorError
            end
          end
        end
      rescue Timeout::Error
        Internals::Logger.error("Couldn't cleanly terminate all actors in #{shutdown_timeout} seconds!")
        unless RUBY_PLATFORM == "java" || RUBY_ENGINE == "rbx"
          actors.each do |actor|
            begin
              Actor.kill(actor)
            rescue DeadActorError, MailboxDead
            end
          end
        end
      ensure
        @group.shutdown
        clear_registry
      end

      # Raise Celluloid::StillActive unless this system's thread group is inactive
      def assert_inactive
        @group.assert_inactive
      end

      # How long actors in this system have to terminate cleanly on shutdown
      def shutdown_timeout
        Celluloid.shutdown_timeout
      end
    end
  end
end
