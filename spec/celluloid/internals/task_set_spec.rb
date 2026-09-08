RSpec.describe Celluloid::Internals::TaskSet do
  subject(:task_set) { described_class.new }

  it "starts empty" do
    expect(task_set).to be_empty
  end

  it "adds tasks" do
    task_set << :task_one
    expect(task_set).not_to be_empty
    expect(task_set.to_a).to eq([:task_one])
  end

  it "does not add the same task twice" do
    task_set << :task_one
    task_set << :task_one
    expect(task_set.to_a).to eq([:task_one])
  end

  it "removes tasks" do
    task_set << :task_one
    task_set.delete(:task_one)
    expect(task_set).to be_empty
  end

  it "enumerates the tasks it holds" do
    task_set << :task_one
    task_set << :task_two
    expect(task_set.to_a).to contain_exactly(:task_one, :task_two)
  end

  it "returns the first task added" do
    task_set << :task_one
    task_set << :task_two
    expect(task_set.first).to eq(:task_one)
  end

  # On JRuby and Rubinius, TaskSet is backed by its own synchronized class
  # (see lib/celluloid/internals/task_set.rb); on MRI it is simply an alias
  # for the standard library's Set, which is what this platform exercises.
  if RUBY_PLATFORM == "java" || RUBY_ENGINE == "rbx"
    it "is a synchronized wrapper around Set" do
      expect(described_class).not_to eq(Set)
    end
  else
    it "is an alias for Set on MRI" do
      expect(described_class).to eq(Set)
    end
  end
end
