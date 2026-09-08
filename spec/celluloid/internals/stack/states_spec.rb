RSpec.describe Celluloid::Internals::Stack::DisplayBacktrace do
  let(:dummy_class) do
    Class.new { include Celluloid::Internals::Stack::DisplayBacktrace }
  end
  subject { dummy_class.new }

  it "displays a placeholder when the backtrace is nil" do
    output = ""
    subject.display_backtrace(nil, output)
    expect(output).to include("EMPTY BACKTRACE")
  end

  it "displays each backtrace line, tab-indented" do
    output = ""
    subject.display_backtrace(["foo.rb:1", "bar.rb:2"], output)
    expect(output).to eq("\tfoo.rb:1\n\tbar.rb:2\n\n\n")
  end

  it "prefixes each line with the given indent" do
    output = ""
    subject.display_backtrace(["foo.rb:1"], output, "  ")
    expect(output).to eq("  \tfoo.rb:1\n\n\n")
  end
end

RSpec.describe Celluloid::Internals::Stack::TaskState do
  it "stores the task's class, type, meta, status and backtrace" do
    state = described_class.new(String, :actor, { foo: 1 }, :running, ["a.rb:1"])
    expect(state.task_class).to eq(String)
    expect(state.type).to eq(:actor)
    expect(state.meta).to eq(foo: 1)
    expect(state.status).to eq(:running)
    expect(state.backtrace).to eq(["a.rb:1"])
  end
end

RSpec.describe Celluloid::Internals::Stack::CellState do
  it "dumps the subject's object id and class" do
    state = described_class.new(42, String)
    expect(state.dump).to eq("Celluloid::Cell 0x2a: String")
  end
end

RSpec.describe Celluloid::Internals::Stack::ThreadState do
  it "dumps the thread's object id and role" do
    state = described_class.new(42, nil, :idle_thing)
    expect(state.dump).to eq("Thread 0x2a (idle_thing):\n")
  end

  it "appends the backtrace when present" do
    state = described_class.new(42, ["foo.rb:1"], :other_thing)
    dump = state.dump
    expect(dump).to start_with("Thread 0x2a (other_thing):\n")
    expect(dump).to include("\tfoo.rb:1\n")
  end
end

RSpec.describe Celluloid::Internals::Stack::ActorState do
  subject(:state) { described_class.new }

  before { state.id = 42 }

  context "when idle" do
    before { state.status = :idle }

    it "dumps the actor id without a name" do
      expect(state.dump).to include("Celluloid::Actor 0x2a\n")
    end

    it "includes the name when present" do
      state.name = :bob
      expect(state.dump).to include("Celluloid::Actor 0x2a [bob]\n")
    end

    it "includes the cell dump when a cell is present" do
      cell = Celluloid::Internals::Stack::CellState.new(1, String)
      state.cell = cell
      expect(state.dump).to include(cell.dump)
    end

    it "reports the idle state" do
      expect(state.dump).to include("State: Idle (waiting for messages)\n")
    end

    it "displays the backtrace when present" do
      state.backtrace = ["idle.rb:1"]
      expect(state.dump).to include("\tidle.rb:1\n")
    end

    it "does not append an extra trailing blank line when a backtrace is present" do
      state.backtrace = ["idle.rb:1"]
      expect(state.dump).to eq("Celluloid::Actor 0x2a\nState: Idle (waiting for messages)\n\tidle.rb:1\n\n\n")
    end

    it "appends a trailing blank line when no backtrace is present" do
      expect(state.dump).to eq("Celluloid::Actor 0x2a\nState: Idle (waiting for messages)\n\n")
    end
  end

  context "when running" do
    before { state.status = :running }

    it "reports the running state and lists its tasks" do
      state.tasks = [
        Celluloid::Internals::Stack::TaskState.new(String, :actor, {}, :running, nil),
      ]
      dump = state.dump
      expect(dump).to include("State: Running (executing tasks)\n")
      expect(dump).to include("\tTasks:\n")
      expect(dump).to include("1) String[actor]: running\n")
    end

    it "displays the backtrace when present" do
      state.backtrace = ["running.rb:1"]
      state.tasks = []
      expect(state.dump).to include("\trunning.rb:1\n")
    end

    it "includes task meta and backtrace when a task has a backtrace" do
      state.tasks = [
        Celluloid::Internals::Stack::TaskState.new(String, :actor, { foo: 1 }, :running, ["task.rb:1"]),
      ]
      dump = state.dump
      expect(dump).to include({ foo: 1 }.inspect)
      expect(dump).to include("\t\ttask.rb:1\n")
    end

    it "omits meta and backtrace when a task has none" do
      state.tasks = [
        Celluloid::Internals::Stack::TaskState.new(String, :actor, {}, :running, nil),
      ]
      expect(state.dump.scan("\ttask.rb:1")).to be_empty
    end
  end
end
