RSpec.describe Celluloid::Internals::Method, actor_system: :global do
  class MethodExampleActor
    include Celluloid

    def greet(name)
      "Hello, #{name}"
    end
  end

  let(:actor) { MethodExampleActor.new }
  after { actor.terminate if actor.alive? }

  subject { actor.method(:greet) }

  it "raises NoMethodError if the actor doesn't respond to the given method" do
    expect { actor.method(:no_such_method) }.to raise_error(NoMethodError)
  end

  it "exposes the arity of the wrapped method" do
    expect(subject.arity).to eq(1)
  end

  it "exposes the name of the wrapped method" do
    expect(subject.name).to eq(:greet)
  end

  it "exposes the parameters of the wrapped method" do
    expect(subject.parameters).to eq([[:req, :name]])
  end

  it "invokes the wrapped method via #call" do
    expect(subject.call("World")).to eq("Hello, World")
  end

  it "inspects as the actor's class and method name" do
    expect(subject.inspect).to eq("#<Celluloid::Internals::Method MethodExampleActor#greet>")
  end
end
