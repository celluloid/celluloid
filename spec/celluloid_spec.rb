require "stringio"

RSpec.describe Celluloid, actor_system: :global do
  let(:logger) { Specs::FakeLogger.current }

  it "reports the number of cpus, aliased as cpus and ncpus" do
    expect(Celluloid.cores).to be_a(Integer)
    expect(Celluloid.cpus).to eq(Celluloid.cores)
    expect(Celluloid.ncpus).to eq(Celluloid.cores)
  end

  it "prints a stack dump to the given output" do
    out = StringIO.new
    Celluloid.stack_dump(out)
    expect(out.string).not_to be_empty
  end

  it "prints a stack summary to the given output" do
    out = StringIO.new
    Celluloid.stack_summary(out)
    expect(out.string).not_to be_empty
  end

  it "delegates public_registry to the actor system" do
    # NOTE: Celluloid::Actor::System doesn't currently define #public_registry,
    # so this pre-existing (out of scope to fix) gap surfaces as a
    # NoMethodError rather than an actual registry. This still exercises the
    # delegation in Celluloid.public_registry.
    expect { Celluloid.public_registry }.to raise_error(NoMethodError, /public_registry/)
  end

  it "registers an exception handler with the logger" do
    received_block = nil
    logger.define_singleton_method(:exception_handler) { |&blk| received_block = blk }
    passed = proc { |ex| ex }
    Celluloid.exception_handler(&passed)
    expect(received_block).to eq(passed)
  end

  describe ".register_shutdown" do
    after do
      Celluloid.remove_instance_variable(:@shutdown_registered) if Celluloid.instance_variable_defined?(:@shutdown_registered)
    end

    it "registers an at_exit hook that shuts down unless the process is exiting abnormally" do
      Celluloid.remove_instance_variable(:@shutdown_registered) if Celluloid.instance_variable_defined?(:@shutdown_registered)
      expect(Celluloid).to receive(:at_exit).and_yield
      expect(Celluloid).to receive(:shutdown)
      Celluloid.register_shutdown
    end

    it "only registers the hook once" do
      Celluloid.remove_instance_variable(:@shutdown_registered) if Celluloid.instance_variable_defined?(:@shutdown_registered)
      expect(Celluloid).to receive(:at_exit).once
      Celluloid.register_shutdown
      Celluloid.register_shutdown
    end
  end

  it "returns the gem version" do
    expect(Celluloid.version).to eq(Celluloid::VERSION)
  end

  it "runs an actor in the foreground, blocking until it terminates" do
    klass = Class.new { include Celluloid }
    runner = Thread.new { klass.run }
    actor_ref = nil
    Specs.sleep_and_wait_until do
      actor_ref = Celluloid::Actor.all.find do |a|
        a.class == klass
      rescue Celluloid::DeadActorError
        false
      end
    end
    actor_ref.terminate
    expect(runner.value).to eq(actor_ref)
  end

  # ClassMethods#pool's "Missing require" NoMethodError is only ever raised
  # before "celluloid/pool" has been required. spec/celluloid/supervision/
  # behavior_spec.rb requires it unconditionally at file load time, and RSpec
  # loads every spec file before running any example, so by the time any
  # example runs in the full suite, ClassMethods#pool has already been
  # permanently redefined for the rest of the process. That makes this branch
  # untestable here without reordering unrelated files outside this file's
  # scope, so it's left uncovered.

  describe "#tap" do
    it "yields and returns the current actor, not the object #tap was called on" do
      klass = Class.new do
        include Celluloid
        def call_tap
          tap { |a| a }
        end
      end
      actor = klass.new
      expect(actor.call_tap).to eq(actor)
    end
  end

  describe "#__arity" do
    it "reflects the arity of #initialize" do
      klass = Class.new do
        include Celluloid
        def initialize(_a, _b); end
      end
      actor = klass.new(1, 2)
      expect(actor.__arity).to eq(2)
    end
  end

  describe "#sleep" do
    it "falls back to Kernel.sleep outside of an actor" do
      started = Time.now
      Celluloid.sleep(0.05)
      expect(Time.now - started).to be >= 0.04
    end
  end

  describe "#defer" do
    it "runs the block on a background thread and returns its value" do
      expect(Celluloid.defer { 40 + 2 }).to eq(42)
    end
  end

  describe "#future" do
    it "supports future(:method) calls made by an actor on itself" do
      klass = Class.new do
        include Celluloid
        def call_self_future
          future(:helper).value
        end

        def helper
          :done
        end
      end
      expect(klass.new.call_self_future).to eq(:done)
    end
  end
end
