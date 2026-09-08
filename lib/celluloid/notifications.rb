module Celluloid
  # Pub/sub-style notifications between actors
  module Notifications
    # The Fanout actor used to route all notifications
    def self.notifier
      Actor[:notifications_fanout] || raise(DeadActorError, "notifications fanout actor not running")
    end

    # Publish a message under the given pattern to all subscribers
    def publish(pattern, *args)
      Celluloid::Notifications.notifier.publish(pattern, *args)
    rescue DeadActorError
      # Bad shutdown logic. Oh well....
      # TODO: needs a tests
    end

    module_function :publish

    # Subscribe the current actor to a pattern, dispatching to the given method
    def subscribe(pattern, method)
      Celluloid::Notifications.notifier.subscribe(Actor.current, pattern, method)
    end

    # Remove one or more subscriptions
    def unsubscribe(*args)
      Celluloid::Notifications.notifier.unsubscribe(*args)
    end

    # Actor that routes published notifications out to their subscribers
    class Fanout
      include Celluloid
      trap_exit :prune

      def initialize
        @subscribers = []
        @listeners_for = {}
      end

      # Subscribe an actor to a pattern, dispatching to the given method
      def subscribe(actor, pattern, method)
        subscriber = Subscriber.new(actor, pattern, method).tap do |s|
          @subscribers << s
        end
        link actor
        @listeners_for.clear
        subscriber
      end

      # Remove a subscriber (or anything matching it)
      def unsubscribe(subscriber)
        @subscribers.reject! { |s| s.matches?(subscriber) }
        @listeners_for.clear
      end

      # Publish a message under the given pattern to matching subscribers
      def publish(pattern, *args)
        listeners_for(pattern).each { |s| s.publish(pattern, *args) }
      end

      # All subscribers currently listening for the given pattern
      def listeners_for(pattern)
        @listeners_for[pattern] ||= @subscribers.select { |s| s.subscribed_to?(pattern) }
      end

      # Does the given pattern currently have any listeners?
      def listening?(pattern)
        listeners_for(pattern).any?
      end

      # Remove subscriptions belonging to an actor that has exited
      def prune(actor, _reason = nil)
        @subscribers.reject! { |s| s.actor == actor }
        @listeners_for.clear
      end
    end

    # A single actor's subscription to a notification pattern
    class Subscriber
      attr_accessor :actor, :pattern, :method

      def initialize(actor, pattern, method)
        @actor = actor
        @pattern = pattern
        @method = method
      end

      # Deliver a notification to the subscribing actor
      def publish(pattern, *args)
        actor.async method, pattern, *args
      rescue DeadActorError
        # TODO: needs a tests
        # Bad shutdown logic. Oh well....
      end

      # Does this subscriber match the given pattern?
      def subscribed_to?(pattern)
        !pattern || @pattern === pattern.to_s || @pattern === pattern
      end

      # Does this subscriber match the given subscriber or pattern?
      def matches?(subscriber_or_pattern)
        self === subscriber_or_pattern ||
          @pattern && @pattern === subscriber_or_pattern
      end
    end
  end

  # Publish a message under the given pattern via the default notifier
  def self.publish(*args)
    Notifications.publish(*args)
  end
end
