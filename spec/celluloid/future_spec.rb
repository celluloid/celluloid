RSpec.describe Celluloid::Future, actor_system: :global do
  it "creates future objects that can be retrieved later" do
    future = Celluloid::Future.new { 40 + 2 }
    expect(future.value).to eq(42)
  end

  it "passes arguments to future blocks" do
    future = Celluloid::Future.new(40) { |n| n + 2 }
    expect(future.value).to eq(42)
  end

  it "reraises exceptions that occur when the value is retrieved" do
    class ExampleError < StandardError; end

    future = Celluloid::Future.new { raise ExampleError, "oh noes crash!" }
    expect { future.value }.to raise_exception(ExampleError)
  end

  it "knows if it's got a value yet" do
    queue = Queue.new
    future = Celluloid::Future.new { queue.pop }

    expect(future).not_to be_ready
    queue << nil # let it continue

    Specs.sleep_and_wait_until { future.ready? }

    expect(future).to be_ready
  end

  it "raises TaskTimeout when the future times out" do
    future = Celluloid::Future.new { sleep 2 }
    expect { future.value(1) }.to raise_exception(Celluloid::TaskTimeout)
  end

  it "cancels future" do
    future = Celluloid::Future.new { sleep 3600 }
    future.cancel(StandardError.new("cancelled"))
    expect { future.value }.to raise_exception(StandardError, "cancelled")
  end

  it "delivers results to multiple concurrent waiters" do
    future = Celluloid::Future.new { sleep 0.2; 42 }

    waiter_class = Class.new do
      include Celluloid
      def wait_on(future)
        future.value
      end
    end

    waiters = 3.times.map { waiter_class.new }
    results = waiters.map { |w| w.future(:wait_on, future) }
    expect(results.map(&:value)).to eq([42, 42, 42])
  end

  it "raises Celluloid::TimedOut when a call from within an actor times out" do
    future = Celluloid::Future.new { sleep 1 }
    waiter_class = Class.new do
      include Celluloid
      def wait_for(future, timeout)
        future.value(timeout)
      end
    end
    waiter = waiter_class.new

    logger = Specs::FakeLogger.current
    allow(logger).to receive(:crash).with("Actor crashed!", Celluloid::TimedOut)
    expect { waiter.wait_for(future, 0.1) }.to raise_exception(Celluloid::TimedOut, "Timed out")
  end

  describe "#execute" do
    it "dispatches a Call::Sync for the given method to the receiver" do
      future = Celluloid::Future.new
      mailbox = Celluloid::Mailbox.new
      future.execute(mailbox, :some_method, [1, 2], nil)

      call = mailbox.receive
      expect(call).to be_a(Celluloid::Call::Sync)
      expect(call.method).to eq(:some_method)
      expect(call.arguments).to eq([1, 2])
    end

    it "raises if a call is already in progress" do
      future = Celluloid::Future.new
      mailbox = Celluloid::Mailbox.new
      future.execute(mailbox, :foo, [], nil)
      expect { future.execute(mailbox, :bar, [], nil) }.to raise_error("already calling")
    end
  end

  # Future.new(&block) always routes through the .new class method override
  # above, which itself calls `new` (with no block) to allocate the Future and
  # dispatches the work on a separate ThreadHandle. That means #initialize's
  # own `if block` branch (which references an undefined `args` local and
  # would raise NameError if it ever ran) is dead code, unreachable through
  # the public API, and left uncovered rather than exercised artificially.
end
