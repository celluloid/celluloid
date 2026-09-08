RSpec.describe Celluloid::Supervision::Container::Behavior do
  class WellBehaved
    include Celluloid
  end

  # A second, independent behavior (with its own `:configuration` injection)
  # solely so a config can match two behaviors at once, below. Deliberately
  # does not require "celluloid/pool", which would leak a global side effect
  # into unrelated specs (see spec/celluloid_spec.rb's "ClassMethods#pool").
  class SecondBehaviorForMutantTest
    include Celluloid::Supervision::Container::Behavior
    identifier! :second_behavior_identifier
    configuration { @configuration }
  end

  let(:typeless) do
    {
      as: :testing_behaviors,
      supervises: [
        {
          as: :testing_behaved_instances,
          type: WellBehaved
        }
      ]
    }
  end

  let(:normal) do
    {
      as: :testing_behaviors,
      supervises: [
        {
          as: :testing_behaved_instances,
          type: WellBehaved
        }
      ]
    }
  end

  let(:mutant) do
    {
      as: :testing_behaviors,
      supervise: [],
      supervises: [
        {
          as: :testing_behaved_instances,
          type: WellBehaved
        }
      ]
    }
  end

  subject { Celluloid::Supervision::Configuration.new }

  it("detects default type if not provided, and provides it") do
  end

  it("prejudicially rejects mutants") do
    expect { subject.define(mutant) }.to raise_error(Celluloid::Supervision::Container::Behavior::Error::Mutant)
  end

  it("rejects configurations that match more than one type of behavior") do
    expect {
      subject.define(as: :multi_behavior_test, type: WellBehaved, second_behavior_identifier: true, supervise: [])
    }.to raise_error(Celluloid::Supervision::Container::Behavior::Error::Mutant, /More than one type of behavior expected/)
  end

  it("looks up a registered behavior class by its identifier") do
    expect(Celluloid::Supervision::Container::Behavior[:supervises]).to eq(Celluloid::Supervision::Container::Tree)
  end

  context("allows definition of new plugins") do
    class TestPlugin
      include Celluloid::Supervision::Container::Behavior
      identifier! :identifying_parameter, :aliased_identifier
    end

    xit("and adds a plugin parameter") do
      expect(Celluloid::Supervision::Configuration.parameters(:plugins)).to include(:identifying_parameter)
    end

    xit("and adds aliased parameters") do
      expect(Celluloid::Supervision::Configuration.aliases.keys?).to include(:aliased_identifier)
    end
  end

  context("allows inclusion by Module") do
    xit("with automatic addition of injections") do
    end

    xit("with correct handling of injections made") do
    end
  end
end
