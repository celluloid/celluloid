RSpec.describe Celluloid::Proxy::Abstract do
  around do |ex|
    Celluloid.boot
    ex.run
    Celluloid.shutdown
  end

  let(:task_klass) { Celluloid.task_class }
  let(:actor_class) { ExampleActorClass.create(CelluloidSpecs.included_module, task_klass) }
  let(:actor) { actor_class.new "Troy McClure" }

  let(:logger) { Specs::FakeLogger.current }

  it "should be eql? to self" do
    expect(actor.eql?(actor)).to be_truthy
  end

  it "should be eql? to self even if dead" do
    actor.terminate
    expect(actor.eql?(actor)).to be_truthy
  end

  it "should not be eql? to other proxy objects" do
    other_future = Celluloid::Proxy::Future.new(actor.mailbox, actor.__klass__)

    expect(actor.future.eql?(other_future)).to be_truthy
  end

  it "should be possible to compare with non-proxy objects" do
    expect(actor.eql?("string")).to be_falsey
    expect("string".eql?(actor)).to be_falsey
  end

  it "inspects as the wrapped class name" do
    expect(actor.async.inspect).to eq("#<Celluloid::Proxy::Async(#{actor.__klass__})>")
  end

  describe Celluloid::Proxy::Actor do
    it "shows the mailbox address while alive" do
      proxy = Celluloid::Proxy::Actor.new(actor.mailbox, actor.thread)
      expect(proxy.inspect).to eq("#<Celluloid::Proxy::Actor(#{actor.mailbox.address}) alive>")
    end

    it "fails to fall back to its dead-actor message when the mailbox address raises DeadActorError" do
      # NOTE: this documents an existing bug, not fixed here since this
      # spec only covers lib/celluloid/proxy/actor.rb: `rescue
      # DeadActorError` can never actually match, because this class is
      # declared as `class Celluloid::Proxy::Actor < ...` (compact form),
      # so the bare `DeadActorError` constant isn't resolvable in this
      # lexical scope (it would need to be `::Celluloid::DeadActorError`).
      # Evaluating the rescue clause itself raises a NameError instead.
      dead_mailbox = Object.new
      def dead_mailbox.address
        raise Celluloid::DeadActorError, "actor already terminated"
      end

      proxy = Celluloid::Proxy::Actor.new(dead_mailbox, nil)
      expect { proxy.inspect }.to raise_error(NameError, /DeadActorError/)
    end
  end

  describe Celluloid::Proxy::Future do
    it "raises an error when given a block, since futures don't support blocks yet" do
      expect { actor.future.greet {} }.to raise_error(RuntimeError, "Cannot use blocks with futures yet")
    end
  end

  describe Celluloid::Proxy::Async do
    it "raises an error when given a block, since async doesn't support blocks yet" do
      expect { actor.async.greet {} }.to raise_error(RuntimeError, "Cannot use blocks with async yet")
    end
  end

  describe Celluloid::Proxy::Block do
    it "raises when invoked outside of any running task" do
      block = Celluloid::Proxy::Block.new(nil, nil, nil)
      expect { block.to_proc.call(:some_value) }.to raise_error(RuntimeError, "No task to suspend")
    end
  end
end
