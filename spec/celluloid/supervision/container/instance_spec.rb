RSpec.describe Celluloid::Supervision::Container::Instance, actor_system: :global do
  class InstanceTimeoutActor
    include Celluloid
    def initialize
      raise Celluloid::TaskTimeout, "boom"
    end
  end

  class InstanceExplodingActor
    include Celluloid
    def initialize
      raise "kaboom"
    end
  end

  class InstanceAccessorActor
    include Celluloid
    def identity
      :testing
    end
  end

  let(:registry) { Celluloid.actor_system.registry }
  let(:logger) { Specs::FakeLogger.current }

  it("logs and re-raises Celluloid::TaskTimeout while starting an actor") do
    allow(logger).to receive(:crash)
    expect(Celluloid::Internals::Logger).to receive(:error).with(/TaskTimeout/)
    expect {
      described_class.new(type: InstanceTimeoutActor, method: "new", registry: registry)
    }.to raise_exception(Celluloid::TaskTimeout)
  end

  it("logs and re-raises other errors raised while starting an actor") do
    allow(logger).to receive(:crash)
    expect(Celluloid::Internals::Logger).to receive(:error).with(/Error \( RuntimeError \)/)
    expect {
      described_class.new(type: InstanceExplodingActor, method: "new", registry: registry)
    }.to raise_exception(RuntimeError, "kaboom")
  end

  it("defines accessors on Celluloid::Actor::System as well as on Celluloid") do
    described_class.new(
      type: InstanceAccessorActor,
      as: :instance_accessor_target,
      accessors: [:instance_accessor_reader],
      method: "new",
      registry: registry
    )
    expect(Celluloid.actor_system.instance_accessor_reader.identity).to eq(:testing)
  end
end
