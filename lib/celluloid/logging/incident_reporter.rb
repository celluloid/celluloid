require "logger"

module Celluloid
  # Subscribes to log incident topics to report on them.
  class IncidentReporter
    include Celluloid
    include Celluloid::Notifications

    # get the time from the event
    class Formatter < ::Logger::Formatter
      def call(severity, _time, progname, msg)
        super(severity, msg.time, progname, msg.message)
      end
    end

    # Create a new IncidentReporter, forwarding args to Logger.new, and subscribe
    # to all incident topics.
    def initialize(*args)
      subscribe(/log\.incident/, :report)
      @logger = ::Logger.new(*args)
      @logger.formatter = Formatter.new
      @silenced = false
    end

    # Log an incident's events to the underlying logger, unless silenced.
    def report(_topic, incident)
      return if @silenced

      header = "INCIDENT"
      header << " AT #{incident.triggering_event.time}" if incident.triggering_event
      @logger << header
      @logger << "\n"
      @logger << "====================\n"
      incident.events.each do |event|
        @logger.add(event.severity, event, event.progname)
      end
      @logger << "====================\n"
    end

    # Stop reporting incidents.
    def silence
      @silenced = true
    end

    # Resume reporting incidents.
    def unsilence
      @silenced = false
    end

    # Is this reporter currently silenced?
    def silenced?
      @silenced
    end
  end
end
