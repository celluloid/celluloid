RSpec.describe Celluloid::Supervision::Service::Root, actor_system: :global do
  class ServiceSpecActor
    include Celluloid
    def identity
      :testing
    end
  end

  describe(".deploy") do
    subject(:supervisor) { described_class.deploy([{ as: :service_deploy_test, type: ServiceSpecActor }]) }

    after(:each) { supervisor.terminate if supervisor.alive? }

    it("deploys the given instances directly, bypassing .define") do
      expect(supervisor.actors).not_to be_empty
      expect(Celluloid.actor_system[:service_deploy_test]).to be_alive
    end
  end

  describe("#provider") do
    let(:logger) { Specs::FakeLogger.current }
    subject(:root) { described_class.new }

    after(:each) { root.terminate if root.alive? }

    it("attempts to resolve `Celluloid.root_services`, which is undefined at the top level" \
       " (a pre-existing bug -- only `Celluloid.actor_system.root_services` exists)") do
      allow(logger).to receive(:crash)
      expect { root.provider }.to raise_exception(NoMethodError, /root_services/)
    end
  end
end
