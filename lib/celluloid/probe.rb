require "celluloid"

# !!! DO NOT INTRODUCE ADDITIONAL GLOBAL VARIABLES !!!
# rubocop:disable Style/GlobalVars
$CELLULOID_MONITORING = true
# rubocop:enable Style/GlobalVars

module Celluloid
  # Publishes actor lifecycle events (creation, naming, death, linking) as
  # Celluloid::Notifications so external tools can monitor a running system
  class Probe
    include Celluloid
    include Celluloid::Notifications

    NOTIFICATIONS_TOPIC_BASE = "celluloid.events.%s".freeze
    EVENTS_BUFFER = Queue.new

    class << self
      # Start the probe actor under supervision, unless one is already running
      def run
        # spawn the actor if not found
        supervise_as(:probe_actor) unless Actor[:probe_actor] && Actor[:probe_actor].alive?
      end

      # Start the probe actor directly, without a supervisor
      def run_without_supervision
        Actor[:probe_actor] = Celluloid::Probe.new
      end

      # Record that a new actor was created
      def actor_created(actor)
        trigger_event(:actor_created, actor)
      end

      # Record that an actor was given a registered name
      def actor_named(actor)
        trigger_event(:actor_named, actor)
      end

      # Record that an actor has died
      def actor_died(actor)
        trigger_event(:actor_died, actor)
      end

      # Record that two actors have been linked
      def actors_linked(a, b)
        a = find_actor(a)
        b = find_actor(b)
        trigger_event(:actors_linked, a, b)
      end

      private

      def trigger_event(name, *args)
        # !!! DO NOT INTRODUCE ADDITIONAL GLOBAL VARIABLES !!!
        # rubocop:disable Style/GlobalVars
        return unless $CELLULOID_MONITORING
        # rubocop:enable Style/GlobalVars

        EVENTS_BUFFER << [name, args]
        probe_actor = Actor[:probe_actor]
        probe_actor.async.process_queue if probe_actor
      end

      def find_actor(obj)
        if obj.__send__(:class) == Actor
          obj
        elsif owner = obj.instance_variable_get(OWNER_IVAR)
          owner
        end
      end
    end

    def initialize
      async.process_queue
    end

    # Drain and dispatch all currently buffered events
    def process_queue
      until EVENTS_BUFFER.empty?
        event = EVENTS_BUFFER.pop
        dispatch_event(*event)
      end
    end

    # Publish a single buffered event as a notification
    def dispatch_event(cmd, args)
      publish(NOTIFICATIONS_TOPIC_BASE % cmd, args)
    end
  end
end
