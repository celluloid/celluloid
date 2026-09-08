RSpec.describe Celluloid::Task::Fibered, actor_system: :within do
  it_behaves_like "a Celluloid Task" if Celluloid.task_class == Celluloid::Task::Fibered

  # The examples below construct Celluloid::Task::Fibered directly so they run
  # regardless of which task class is globally configured.
  let(:actor) { MockActor.new }

  before do
    Thread.current[:celluloid_actor] = actor
  end

  after do
    Thread.current[:celluloid_actor] = nil
  end

  it "raises Fibered::StackError when the fiber's stack overflows" do
    recurse = nil
    recurse = lambda { |n| n + recurse.call(n + 1) }
    task = described_class.new(:t, {}) { recurse.call(0) }
    expect { task.resume }.to raise_exception(Celluloid::Task::Fibered::StackError, /Fiber-stack-errors/)
  end

  it "raises DeadTaskError when delivering to a fiber that has already finished" do
    task = described_class.new(:t, {}) { Celluloid::Task.suspend(:waiting) }
    task.resume
    task.resume
    expect(task).not_to be_running

    # MRI's Fiber body has one extra internal yield after the block returns
    # (a workaround for a memory leak, see Fibered#create), so the underlying
    # Fiber isn't truly dead yet after only two resumes.
    task.deliver(nil) if RUBY_ENGINE == "ruby"
    expect { task.deliver(nil) }.to raise_error(Celluloid::DeadTaskError, /cannot resume a dead task/)
  end
end
