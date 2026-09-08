RSpec.describe Celluloid::Task, actor_system: :within do
  let(:logger) { Specs::FakeLogger.current }
  let(:actor) { MockActor.new }

  before do
    Thread.current[:celluloid_actor] = actor
  end

  after do
    Thread.current[:celluloid_actor] = nil
  end

  it "raises unless a concrete subclass implements #create" do
    expect { Celluloid::Task.new(:t, {}) {} }.to raise_error(RuntimeError, "Implement Celluloid::Task#create")
  end

  it "warns instead of resuming a task that has already finished" do
    task = Celluloid.task_class.new(:t, {}) { :done }
    task.resume
    expect(task).not_to be_running

    expect(logger).to receive(:warn).with(/Attempted to resume a dead task/)
    task.resume
  end

  it "raises DeadTaskError when terminating an already-dead task" do
    task = Celluloid.task_class.new(:t, {}) { :done }
    task.resume
    expect { task.terminate }.to raise_error(Celluloid::DeadTaskError, "task is already dead")
  end

  it "inspects with its type, meta, and status" do
    task = Celluloid.task_class.new(:footype, {}) { Celluloid::Task.suspend(:waiting) }
    expect(task.inspect).to match(/@type=:footype/)
    expect(task.inspect).to match(/@status=:new/)
  end

  describe "#guard" do
    it "does nothing when the log level isn't debug" do
      task = Celluloid.task_class.new(:t, {}) { Celluloid::Task.suspend(:x) }
      expect { task.guard("a message") }.not_to raise_error
    end

    it "raises the message when guard_warnings is disabled and the level is debug" do
      allow(logger).to receive(:level).and_return(Logger::DEBUG)
      task = Celluloid.task_class.new(:t, {}) { Celluloid::Task.suspend(:x) }
      expect { task.guard("a message") }.to raise_error("a message")
    end

    it "warns instead of raising when guard_warnings is enabled and the level is debug" do
      allow(logger).to receive(:level).and_return(Logger::DEBUG)
      task = Celluloid.task_class.new(:t, {}) { Celluloid::Task.suspend(:x) }
      task.guard_warnings = true
      expect(logger).to receive(:warn).with("a message")
      task.guard("a message")
    end
  end

  # #name_current_thread only does anything on JRuby (it renames the native
  # java.lang.Thread for easier debugging); on MRI/Rubinius it's a no-op, so
  # its body (Task#name_current_thread lines past the platform check) can't
  # be exercised here.
end
