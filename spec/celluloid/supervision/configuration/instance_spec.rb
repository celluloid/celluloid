RSpec.describe Celluloid::Supervision::Configuration::Instance do
  after(:each) { Celluloid::Supervision::Configuration.resync_parameters }

  subject { described_class.new }

  describe("#injection!") do
    it("stores a proc under the given injection point") do
      injected = proc { :ran }
      subject.injection!(:before_start, injected)
      expect(subject.configuration[:injections][:before_start]).to eq(injected)
    end
  end

  describe("#injections!") do
    it("raises, as it references an undefined local variable (a pre-existing bug)") do
      expect { subject.injections!(proc {}) }.to raise_exception(NameError)
    end
  end

  describe("#merge!") do
    it("merges the given values into the configuration in place") do
      subject.define(type: Object)
      subject.merge!(extra: :value)
      expect(subject.get(:extra)).to eq(:value)
    end
  end

  describe("#merge") do
    it("raises Error::Invalid for anything but a Hash or Configuration") do
      expect { subject.merge("nope") }.to raise_exception(Celluloid::Supervision::Configuration::Error::Invalid)
    end

    it("merges with another Configuration by delegating to its #configuration reader") do
      other = Celluloid::Supervision::Configuration.new
      # Celluloid::Supervision::Configuration has no public `#configuration`
      # reader, so this branch currently cannot succeed; it raises instead.
      expect { subject.merge(other) }.to raise_exception(NoMethodError)
    end
  end

  describe("#key?") do
    it("reports whether a configuration key is present") do
      subject.define(type: Object)
      expect(subject.key?(:type)).to be_truthy
      expect(subject.key?(:nonexistent)).to be_falsey
    end
  end

  describe("#set and #get") do
    it("stores and retrieves values by key") do
      subject.set(:custom, :value)
      expect(subject.get(:custom)).to eq(:value)
    end
  end

  describe("#delete") do
    it("removes a key from the configuration") do
      subject.define(type: Object)
      subject.delete(:type)
      expect(subject.key?(:type)).to be_falsey
    end
  end
end
