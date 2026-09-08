RSpec.describe Celluloid::Call::Sync, actor_system: :global do
  # TODO: these should be Call::Sync unit tests (without working on actual actors)

  let(:actor) { CallExampleActor.new }
  let(:logger) { Specs::FakeLogger.current }

  context "when obj does not respond to a method" do
    it "raises a NoMethodError" do
      allow(logger).to receive(:crash).with("Actor crashed!", NoMethodError)

      expect do
        actor.the_method_that_was_not_there
      end.to raise_exception(NoMethodError)
    end

    context "when obj raises during inspect" do
      it "should emulate obj.inspect" do
        allow(logger).to receive(:crash).with("Actor crashed!", NoMethodError)
      end
    end
  end

  it "aborts with ArgumentError when a method is called with too many arguments" do
    allow(logger).to receive(:crash).with("Actor crashed!", ArgumentError)

    expect do
      actor.actual_method("with too many arguments")
    end.to raise_exception(ArgumentError)
  end

  it "preserves call chains across synchronous calls" do
    actor2 = CallExampleActor.new(actor)

    uuid, next_actor_uuid = actor2.chained_call_ids
    expect(uuid).to eq next_actor_uuid
  end
end

RSpec.describe Celluloid::Call, actor_system: :global do
  let(:logger) { Specs::FakeLogger.current }

  it "raises when a block is passed while the sender is in exclusive mode" do
    receiver_class = Class.new do
      include Celluloid
      def act
        yield
      end
    end
    sender_class = Class.new do
      include Celluloid
      def call_with_block(receiver)
        exclusive { receiver.act {} }
      end
    end
    receiver = receiver_class.new
    sender = sender_class.new

    allow(logger).to receive(:crash).with("Actor crashed!", RuntimeError)
    expect { sender.call_with_block(receiver) }
      .to raise_exception(RuntimeError, "Cannot execute blocks on sender in exclusive mode")
  end

  it "raises ArgumentError when a splat method is called with too few mandatory arguments" do
    actor_class = Class.new do
      include Celluloid
      def needs_three(a, b, c, *rest)
        [a, b, c, rest]
      end
    end
    actor = actor_class.new

    allow(logger).to receive(:crash).with("Actor crashed!", ArgumentError)
    expect { actor.needs_three(1, 2) }
      .to raise_exception(ArgumentError, "wrong number of arguments (2 for 3+)")
  end
end
