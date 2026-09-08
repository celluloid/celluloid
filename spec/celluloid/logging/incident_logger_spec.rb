RSpec.describe Celluloid::IncidentLogger do
  subject(:logger) { described_class.new }

  describe "Severity#severity_to_string" do
    it "converts each known severity constant to its name" do
      expect(logger.severity_to_string(described_class::TRACE)).to eq("TRACE")
      expect(logger.severity_to_string(described_class::DEBUG)).to eq("DEBUG")
      expect(logger.severity_to_string(described_class::INFO)).to eq("INFO")
      expect(logger.severity_to_string(described_class::WARN)).to eq("WARN")
      expect(logger.severity_to_string(described_class::ERROR)).to eq("ERROR")
      expect(logger.severity_to_string(described_class::FATAL)).to eq("FATAL")
      expect(logger.severity_to_string(described_class::UNKNOWN)).to eq("UNKNOWN")
    end

    it "returns nil for an unrecognized severity" do
      expect(logger.severity_to_string(999)).to be_nil
    end
  end

  describe "#initialize" do
    it "defaults progname to 'default'" do
      expect(logger.progname).to eq("default")
    end

    it "accepts an explicit progname" do
      logger = described_class.new("myapp")
      expect(logger.progname).to eq("myapp")
    end

    it "defaults level, threshold and sizelimit" do
      expect(logger.level).to eq(described_class::DEBUG)
      expect(logger.threshold).to eq(described_class::ERROR)
      expect(logger.sizelimit).to eq(100)
    end

    it "accepts explicit options" do
      logger = described_class.new(nil, level: described_class::WARN, threshold: described_class::FATAL, sizelimit: 5)
      expect(logger.level).to eq(described_class::WARN)
      expect(logger.threshold).to eq(described_class::FATAL)
      expect(logger.sizelimit).to eq(5)
    end
  end

  describe "#add" do
    it "buffers a message under its progname and severity" do
      logger.add(described_class::WARN, "uh oh")
      expect(logger.buffers[logger.progname][described_class::WARN]).not_to be_empty
    end

    it "raises when the severity is below the logging level" do
      # NOTE: this exposes an existing bug: the early-return references `event`
      # before it is ever assigned, which raises instead of returning quietly.
      logger.level = described_class::WARN
      expect { logger.add(described_class::DEBUG, "should be skipped") }.to raise_error(NameError, /event/)
    end

    it "uses the given progname as the message when no message or block is given" do
      logger.add(described_class::WARN, nil, "just a progname")
      event = logger.buffers[logger.progname][described_class::WARN].shift
      expect(event.message).to eq("just a progname")
      expect(event.progname).to eq(logger.progname)
    end

    it "uses a block's return value as the message" do
      logger.add(described_class::WARN) { "block message" }
      event = logger.buffers[logger.progname][described_class::WARN].shift
      expect(event.message).to eq("block message")
    end

    it "returns the id of the logged event" do
      id = logger.add(described_class::WARN, "uh oh")
      expect(id).to be_a(String)
    end

    context "when the severity meets the incident threshold" do
      it "falls back to logging the error when no actor system is running" do
        expect { logger.add(described_class::ERROR, "boom") }.not_to raise_error
      end

      it "publishes an incident to notification subscribers", actor_system: :global do
        subscriber = Class.new do
          include Celluloid
          include Celluloid::Notifications
          define_method(:catch_incident) { |_topic, incident| @incident = incident }
          define_method(:incident) { @incident }
        end.new
        subscriber.subscribe(logger.incident_topic, :catch_incident)

        logger.add(described_class::ERROR, "boom")
        # publishing to the fanout, and delivery to the subscriber, both happen
        # async; these synchronous round-trips wait for both hops to complete
        Celluloid::Notifications.notifier.listening?(logger.incident_topic)
        received = subscriber.incident

        expect(received).to be_a(Celluloid::Incident)
        expect(received.triggering_event.message).to eq("boom")
      end
    end
  end

  describe "severity level methods" do
    it "logs at each named severity level" do
      # TRACE is below the default DEBUG level, so lower the level to capture it too
      logger.level = described_class::TRACE

      logger.trace("trace message")
      logger.debug("debug message")
      logger.info("info message")
      logger.warn("warn message")
      logger.error("error message")
      logger.fatal("fatal message")
      logger.unknown("unknown message")

      messages = logger.flush.map(&:message)
      expect(messages).to include(
        "trace message", "debug message", "info message",
        "warn message", "error message", "fatal message", "unknown message"
      )
    end
  end

  describe "#flush" do
    it "returns and empties all buffered messages, sorted by id" do
      logger.debug("first")
      logger.debug("second")

      flushed = logger.flush

      expect(flushed.map(&:message)).to eq(%w[first second])
      expect(logger.flush).to eq([])
    end
  end

  describe "#clear" do
    it "runs without raising against the current buffers" do
      logger.debug("first")
      expect { logger.clear }.not_to raise_error
    end
  end

  describe "#create_incident" do
    it "wraps the currently buffered messages and the triggering event" do
      logger.debug("earlier message")
      triggering_event = Celluloid::LogEvent.new(described_class::ERROR, "triggering", logger.progname)

      incident = logger.create_incident(triggering_event)

      expect(incident).to be_a(Celluloid::Incident)
      expect(incident.triggering_event).to be(triggering_event)
      expect(incident.events.map(&:message)).to include("earlier message")
    end
  end

  describe "#incident_topic" do
    it "is namespaced by progname" do
      logger = described_class.new("myapp")
      expect(logger.incident_topic).to eq("log.incident.myapp")
    end
  end
end
