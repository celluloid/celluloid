module Celluloid
  # Supervise actor instances in a container.
  module Supervision
    class Container
      include Celluloid

      trap_exit :restart_actor

      class << self
        # Build (but don't deploy) the top-level Configuration for this container.
        def define(options)
          Configuration.define(top(options))
        end

        # Build and deploy the top-level Configuration for this container.
        def deploy(options)
          Configuration.deploy(top(options))
        end

        # Normalize options for a top-level (root of its own tree) container.
        def top(options)
          {
            as: options.delete(:as),
            type: options.delete(:type) || self,
            branch: options.delete(:branch) || :services,
            supervise: options.delete(:supervise) || []
          }
        end

        # Actors or sub-applications to be supervised
        def blocks
          @blocks ||= []
        end

        # Start this application (and watch it with a supervisor)
        def run!(options = {})
          new(options) do |g|
            blocks.each do |block|
              block.call(g)
            end
          end
        end

        # Run the application in the foreground with a simple watchdog
        def run(options = {})
          loop do
            supervisor = run!(options)

            # Take five, toplevel supervisor
            sleep 5 while supervisor.alive? # Why 5?

            Internals::Logger.error "!!! Celluloid::Supervision::Container #{self} crashed. Restarting..."
          end
        end
      end

      finalizer :finalize

      attr_accessor :registry

      # Start the container.
      def initialize(options = {})
        options = { registry: options } if options.is_a? Internals::Registry
        @state = :initializing
        @actors = [] # instances in the container
        @registry = options.delete(:registry) || Celluloid.actor_system.registry
        @branch = options.delete(:branch) || :services
        yield current_actor if block_given?
      end

      execute_block_on_receiver :initialize, :supervise, :supervise_as

      # Start and register a new supervised actor from the given configuration.
      def add(configuration)
        Configuration.valid?(configuration, true)
        @actors << Instance.new(configuration.merge(registry: @registry, branch: @branch))
        @state = :running
        add_accessors configuration
        Actor.current
      end

      # Define a reader method (named after `:as`) for looking up the
      # supervised actor via this container's registry.
      def add_accessors(configuration)
        if configuration[:as] && !methods.include?(configuration[:as])
          self.class.instance_eval do
            define_method(configuration[:as]) do
              @registry[configuration[:as]]
            end
          end
        end
      end

      def remove_accessors; end

      # Terminate and remove a supervised actor, looked up by registered
      # name or by the actor itself.
      def remove(actor)
        actor = Celluloid::Actor[actor] if actor.is_a? Symbol
        instance = find(actor)
        instance.terminate if instance
      end

      # The actors currently supervised by this container.
      def actors
        @actors.map(&:actor)
      end

      # Find the Container::Instance wrapping the given actor.
      def find(actor)
        @actors.find do |instance|
          instance.actor == actor
        end
      end

      # Look up a supervised actor by its registered name.
      def [](actor_name)
        @registry[actor_name]
      end

      # Restart a crashed actor
      def restart_actor(actor, reason)
        return if @state == :shutdown
        instance = find(actor)
        raise "a container instance went missing. This shouldn't be!" unless instance

        if reason
          exclusive { instance.restart }
        else
          instance.cleanup
          @actors.delete(instance)
        end
      end

      # Terminate every supervised actor and mark the container as shut down.
      def shutdown
        @state = :shutdown
        finalize
      end

      private

      def finalize
        if @actors
          @actors.reverse_each do |instance|
            instance.terminate
            @actors.delete(instance)
          end
        end
      end
    end
  end
end
