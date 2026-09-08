RSpec.describe Celluloid::Task::Threaded, actor_system: :within do
  it_behaves_like "a Celluloid Task" if Celluloid.task_class == Celluloid::Task::Threaded

  # The examples below construct Celluloid::Task::Threaded directly so they run
  # regardless of which task class is globally configured (the shared example
  # above only runs when Threaded happens to be Celluloid.task_class).
  let(:actor) { MockActor.new }

  before do
    Thread.current[:celluloid_actor] = actor
  end

  after do
    Thread.current[:celluloid_actor] = nil
  end

  it "runs and resumes on its own thread" do
    task = described_class.new(:foobar, {}) { Celluloid::Task.suspend(:waiting) }
    expect(task.status).to be :new
    task.resume
    expect(task.status).to eq(:waiting)
    task.resume
    expect(task).not_to be_running
  end

  it "propagates exceptions raised inside the task's thread back to the resumer" do
    task = described_class.new(:foobar, {}) { raise "boom" }
    expect { task.resume }.to raise_exception("boom")
  end

  # #deliver's `rescue ThreadError` branch guards against a narrow race between
  # checking @thread.alive? and actually signaling the background thread's
  # condition variable. Reliably forcing that exact race without arbitrary
  # sleeps (and the flakiness that comes with them) isn't practical, so it's
  # left uncovered.
end
