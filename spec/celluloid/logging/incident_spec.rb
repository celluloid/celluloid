RSpec.describe Celluloid::Incident do
  describe "#initialize" do
    it "stores the given events" do
      event = Celluloid::LogEvent.new(Logger::WARN, "warning event", "app")
      incident = described_class.new([event])
      expect(incident.events).to eq([event])
    end

    it "defaults triggering_event to nil" do
      event = Celluloid::LogEvent.new(Logger::WARN, "warning event", "app")
      incident = described_class.new([event])
      expect(incident.triggering_event).to be_nil
    end

    it "stores the triggering event when given" do
      event = Celluloid::LogEvent.new(Logger::ERROR, "error event", "app")
      incident = described_class.new([event], event)
      expect(incident.triggering_event).to be(event)
    end

    it "records the current process id" do
      event = Celluloid::LogEvent.new(Logger::WARN, "warning event", "app")
      incident = described_class.new([event])
      expect(incident.pid).to eq($PROCESS_ID)
    end
  end

  describe "#merge" do
    it "combines the events of this incident with another, sorted by id" do
      first_event = Celluloid::LogEvent.new(Logger::WARN, "first", "app")
      second_event = Celluloid::LogEvent.new(Logger::ERROR, "second", "app")

      incident_a = described_class.new([first_event])
      incident_b = described_class.new([second_event])

      merged = incident_a.merge(incident_b)

      expect(merged.events).to eq([first_event, second_event])
    end

    it "combines the events of multiple incidents" do
      first_event = Celluloid::LogEvent.new(Logger::WARN, "first", "app")
      second_event = Celluloid::LogEvent.new(Logger::ERROR, "second", "app")
      third_event = Celluloid::LogEvent.new(Logger::FATAL, "third", "app")

      incident_a = described_class.new([first_event])
      incident_b = described_class.new([second_event])
      incident_c = described_class.new([third_event])

      merged = incident_a.merge(incident_b, incident_c)

      expect(merged.events).to eq([first_event, second_event, third_event])
    end

    it "preserves the triggering event of the incident merge is called on" do
      first_event = Celluloid::LogEvent.new(Logger::WARN, "first", "app")
      second_event = Celluloid::LogEvent.new(Logger::ERROR, "second", "app")

      incident_a = described_class.new([first_event], first_event)
      incident_b = described_class.new([second_event], second_event)

      merged = incident_a.merge(incident_b)

      expect(merged.triggering_event).to be(first_event)
    end

    it "accepts an array of incidents" do
      first_event = Celluloid::LogEvent.new(Logger::WARN, "first", "app")
      second_event = Celluloid::LogEvent.new(Logger::ERROR, "second", "app")

      incident_a = described_class.new([first_event])
      incident_b = described_class.new([second_event])

      merged = incident_a.merge([incident_b])

      expect(merged.events).to eq([first_event, second_event])
    end
  end
end
