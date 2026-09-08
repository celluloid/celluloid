RSpec.describe Celluloid::Thread do
  subject(:thread) { described_class.new { sleep 5 } }

  after do
    thread.kill
    thread.join
  end

  it "identifies as a celluloid thread" do
    expect(thread.celluloid?).to be true
  end

  it "tracks whether it is busy" do
    expect(thread.busy).to be_nil
    thread.busy = true
    expect(thread.busy).to be true
  end

  it "exposes its celluloid role" do
    thread.role = :actor
    expect(thread.role).to be :actor
  end

  it "exposes its actor" do
    thread[:celluloid_actor] = :the_actor
    expect(thread.actor).to be :the_actor
  end

  it "exposes its task" do
    thread[:celluloid_task] = :the_task
    expect(thread.task).to be :the_task
  end

  it "exposes its mailbox" do
    thread[:celluloid_mailbox] = :the_mailbox
    expect(thread.mailbox).to be :the_mailbox
  end

  it "exposes its call chain id" do
    thread[:celluloid_chain_id] = "abc"
    expect(thread.call_chain_id).to eq("abc")
  end

  describe "#<<" do
    it "pushes onto the thread's queue" do
      queue = Queue.new
      thread[:celluloid_queue] = queue
      thread << :ping
      expect(queue.pop).to be :ping
    end
  end
end
