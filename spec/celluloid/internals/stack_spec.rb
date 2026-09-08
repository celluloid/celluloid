FakeStackThread = Struct.new(:role, :actor, :backtrace)
FakeStackActor = Struct.new(:behavior, :tasks, :thread)
FakeStackBehavior = Struct.new(:subject, :cell) do
  def is_a?(klass)
    klass == Celluloid::Cell ? !!cell : super
  end
end
FakeStackTask = Struct.new(:type, :meta, :status, :backtrace)

RSpec.describe Celluloid::Internals::Stack do
  subject(:stack) { described_class.new(group) }
  let(:group) { [] }

  describe "#initialize" do
    it "starts with no actors or threads" do
      expect(stack.actors).to eq([])
      expect(stack.threads).to eq([])
    end
  end

  describe "#snapshot" do
    context "with a thread playing the actor role" do
      let(:actor) { FakeStackActor.new(FakeStackBehavior.new, [], nil) }
      let(:actor_thread) { FakeStackThread.new(:actor, actor) }
      let(:group) { [actor_thread] }

      it "adds a snapshot of the actor" do
        stack.snapshot
        expect(stack.actors.size).to eq(1)
        expect(stack.actors.first.id).to eq(actor.object_id)
      end

      it "skips threads that haven't set an actor yet" do
        actor_thread.actor = nil
        stack.snapshot
        expect(stack.actors).to be_empty
      end
    end

    context "with a thread not playing the actor role" do
      let(:other_thread) { FakeStackThread.new(:other_thing, nil, ["a.rb:1"]) }
      let(:group) { [other_thread] }

      it "adds a snapshot of the thread" do
        stack.snapshot
        expect(stack.threads.size).to eq(1)
        expect(stack.threads.first.thread_id).to eq(other_thread.object_id)
        expect(stack.threads.first.role).to eq(:other_thing)
      end
    end
  end

  describe "#snapshot_actor" do
    let(:behavior) { FakeStackBehavior.new }
    let(:tasks) { [] }
    let(:actor) { FakeStackActor.new(behavior, tasks, nil) }

    it "marks the actor idle when it has no tasks" do
      state = stack.snapshot_actor(actor)
      expect(state.status).to eq(:idle)
      expect(state.id).to eq(actor.object_id)
    end

    context "when the actor has tasks" do
      let(:task) { FakeStackTask.new(:actor, {}, :running, nil) }
      let(:tasks) { [task] }

      it "marks the actor running and builds a TaskState for each task" do
        state = stack.snapshot_actor(actor)
        expect(state.status).to eq(:running)
        expect(state.tasks.first).to be_a(Celluloid::Internals::Stack::TaskState)
        expect(state.tasks.first.task_class).to eq(FakeStackTask)
      end
    end

    context "when the actor's behavior is a Cell" do
      let(:cell_subject) { "the subject" }
      let(:behavior) { FakeStackBehavior.new(cell_subject, true) }

      it "snapshots the cell" do
        state = stack.snapshot_actor(actor)
        expect(state.cell).to be_a(Celluloid::Internals::Stack::CellState)
        expect(state.cell.subject_class).to eq(String)
      end
    end

    context "when a backtrace is requested" do
      let(:actor_thread) { double("actor thread", backtrace: ["line1"]) }
      let(:actor) { FakeStackActor.new(behavior, [], actor_thread) }

      it "captures the actor's thread backtrace" do
        state = stack.snapshot_actor(actor, true)
        expect(state.backtrace).to eq(["line1"])
      end
    end

    context "when a backtrace is requested but the actor has no thread" do
      it "leaves the backtrace unset" do
        state = stack.snapshot_actor(actor, true)
        expect(state.backtrace).to be_nil
      end
    end
  end

  describe "#snapshot_cell" do
    it "captures the subject's object id and class" do
      cell_subject = Object.new
      behavior = FakeStackBehavior.new(cell_subject)
      state = stack.snapshot_cell(behavior)
      expect(state.subject_id).to eq(cell_subject.object_id)
      expect(state.subject_class).to eq(Object)
    end
  end

  describe "#snapshot_thread" do
    it "captures the thread id and role without a backtrace by default" do
      thread = FakeStackThread.new(:idle_thing)
      state = stack.snapshot_thread(thread)
      expect(state.thread_id).to eq(thread.object_id)
      expect(state.role).to eq(:idle_thing)
      expect(state.backtrace).to be_nil
    end

    it "captures the backtrace when requested" do
      thread = FakeStackThread.new(:idle_thing, nil, ["a.rb:1"])
      state = stack.snapshot_thread(thread, true)
      expect(state.backtrace).to eq(["a.rb:1"])
    end

    it "falls back to an empty backtrace if the thread can't provide one (e.g. Rubinius < 2.5.2.c145)" do
      thread = double("thread", role: :idle_thing)
      allow(thread).to receive(:backtrace).and_raise(NoMethodError)
      state = stack.snapshot_thread(thread, true)
      expect(state.backtrace).to eq([])
    end
  end

  describe "#print" do
    it "prints the dump of every actor and thread to the given output" do
      actor_state = double("actor state", dump: "ACTOR DUMP")
      thread_state = double("thread state", dump: "THREAD DUMP")
      stack.actors << actor_state
      stack.threads << thread_state

      output = StringIO.new
      stack.print(output)

      expect(output.string).to eq("ACTOR DUMPTHREAD DUMP")
    end
  end
end
