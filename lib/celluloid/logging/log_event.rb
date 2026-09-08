module Celluloid
  # Wraps a single log event.
  class LogEvent
    # The id, severity, message, progname and time of this log event.
    attr_accessor :id, :severity, :message, :progname, :time

    # Create a new LogEvent. If a block is given, its return value is used as the message.
    def initialize(severity, message, progname, time = Time.now, &_block)
      # This id should be ordered. For now relies on Celluloid::UUID to be ordered.
      # May want to use a generation/counter strategy for independence of uuid.
      @id = Internals::UUID.generate
      @severity = severity
      @message = block_given? ? yield : message
      @progname = progname
      @time = time
    end

    # Compare events by id, so they can be sorted in the order they were created.
    def <=>(other)
      @id <=> other.id
    end
  end
end
