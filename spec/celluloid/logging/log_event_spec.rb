RSpec.describe Celluloid::LogEvent do
  describe "#initialize" do
    it "stores the severity, message and progname" do
      event = described_class.new(Logger::WARN, "uh oh", "app")

      expect(event.severity).to eq(Logger::WARN)
      expect(event.message).to eq("uh oh")
      expect(event.progname).to eq("app")
    end

    it "defaults time to the current time" do
      event = described_class.new(Logger::INFO, "hello", "app")
      expect(event.time).to be_a(Time)
    end

    it "accepts an explicit time" do
      time = Time.at(0)
      event = described_class.new(Logger::INFO, "hello", "app", time)
      expect(event.time).to eq(time)
    end

    it "uses the block's return value as the message when a block is given" do
      event = described_class.new(Logger::INFO, "ignored", "app") { "computed message" }
      expect(event.message).to eq("computed message")
    end

    it "generates a unique id for each event" do
      event1 = described_class.new(Logger::INFO, "one", "app")
      event2 = described_class.new(Logger::INFO, "two", "app")
      expect(event1.id).not_to eq(event2.id)
    end
  end

  describe "#<=>" do
    it "orders events by id, oldest first" do
      older = described_class.new(Logger::INFO, "older", "app")
      newer = described_class.new(Logger::INFO, "newer", "app")

      expect([newer, older].sort).to eq([older, newer])
      expect(older <=> newer).to be < 0
    end
  end
end
