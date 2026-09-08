RSpec.describe Celluloid::Supervision::Container::Tree do
  class TreeTestActor
    include Celluloid
  end

  it("accepts a nested Configuration as the thing to supervise") do
    nested = Celluloid::Supervision::Configuration.new(type: TreeTestActor)
    expect {
      Celluloid::Supervision::Configuration.new(
        as: :tree_nested_test,
        type: Celluloid::Supervision::Container,
        supervise: nested
      )
    }.not_to raise_exception
  end

  it("raises when given something other than an Array or a Configuration to supervise") do
    expect {
      Celluloid::Supervision::Configuration.new(
        as: :tree_invalid_test,
        type: Celluloid::Supervision::Container,
        supervise: "not-a-list"
      )
    }.to raise_exception(ArgumentError, /No actors given to Tree to supervise/)
  end
end
