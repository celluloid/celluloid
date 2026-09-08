require "stringio"

RSpec.describe Celluloid::IncidentReporter, actor_system: :global do
  let(:output) { StringIO.new }
  let(:reporter) { described_class.new(output) }

  def incident_with_events
    triggering_event = Celluloid::LogEvent.new(Logger::ERROR, "it broke", "app")
    other_event = Celluloid::LogEvent.new(Logger::WARN, "warned first", "app")
    Celluloid::Incident.new([other_event, triggering_event], triggering_event)
  end

  describe "#report" do
    it "writes a header, each event, and a footer to the underlying logger" do
      reporter.report("log.incident.app", incident_with_events)

      expect(output.string).to include("INCIDENT AT")
      expect(output.string).to include("warned first")
      expect(output.string).to include("it broke")
      expect(output.string.scan("====================").size).to eq(2)
    end

    it "omits the timestamp when there is no triggering event" do
      incident = Celluloid::Incident.new([Celluloid::LogEvent.new(Logger::WARN, "warned", "app")])

      reporter.report("log.incident.app", incident)

      expect(output.string).to include("INCIDENT\n")
      expect(output.string).not_to include("INCIDENT AT")
    end

    it "does nothing while silenced" do
      reporter.silence
      reporter.report("log.incident.app", incident_with_events)

      expect(output.string).to eq("")
    end

    it "resumes reporting after being unsilenced" do
      reporter.silence
      reporter.unsilence
      reporter.report("log.incident.app", incident_with_events)

      expect(output.string).not_to eq("")
    end

    it "reports incidents published on a matching topic" do
      reporter
      Celluloid::Notifications.publish("log.incident.app", incident_with_events)
      # publishing delivers via async; a synchronous call queues behind it,
      # so waiting on it here guarantees the report has been processed
      reporter.silenced?

      expect(output.string).to include("INCIDENT")
    end
  end

  describe "#silence, #unsilence and #silenced?" do
    it "defaults to not silenced" do
      expect(reporter.silenced?).to be false
    end

    it "reports itself as silenced after #silence" do
      reporter.silence
      expect(reporter.silenced?).to be true
    end

    it "reports itself as not silenced after #unsilence" do
      reporter.silence
      reporter.unsilence
      expect(reporter.silenced?).to be false
    end
  end
end
