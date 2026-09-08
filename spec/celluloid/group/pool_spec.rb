# set logger early on
require "celluloid/internals/logger"

if Celluloid.group_class == Celluloid::Group::Pool
  RSpec.describe Celluloid::Group::Pool do
    it_behaves_like "a Celluloid Group"
  end
end

# The shared "a Celluloid Group" examples above only run when Pool is
# configured as the default group class (CELLULOID_GROUP_CLASS=Pool), since
# they branch on the global Celluloid.group_class setting. Since Pool is a
# fully usable class regardless of what the default group is, exercise it
# directly here so its pooling behavior is covered under the default config.
RSpec.describe Celluloid::Group::Pool do
  subject { described_class.new }

  let(:logger) { Specs::FakeLogger.current }

  after { subject.shutdown }

  describe "#idle? and #busy?" do
    it "is idle and not busy when nothing has been dispatched" do
      expect(subject.idle?).to eq true
      expect(subject.busy?).to eq false
    end

    it "is busy and not idle while a thread is running work" do
      queue = Queue.new
      subject.get { queue.pop }
      Specs.sleep_and_wait_until { subject.busy? }

      expect(subject.busy?).to eq true
      expect(subject.idle?).to eq false

      queue << nil
      Specs.sleep_and_wait_until { subject.idle? }
    end
  end

  describe "#get" do
    it "creates a new thread when there are no idle threads available" do
      expect(subject.idle_size).to eq 0
      thread = subject.get { Queue.new.pop }
      expect(thread).to be_a(Celluloid::Thread)
      expect(subject.busy_size).to eq 1
    end

    it "reuses an idle thread instead of creating a new one" do
      queue = Queue.new
      first = subject.get { queue.pop }
      queue << nil
      Specs.sleep_and_wait_until { subject.idle? }
      expect(subject.idle_size).to eq 1

      second_queue = Queue.new
      second = subject.get { second_queue.pop }

      expect(second).to equal(first)
      expect(subject.idle_size).to eq 0

      second_queue << nil
      Specs.sleep_and_wait_until { subject.idle? }
    end

    it "raises Celluloid::NotActive once the pool has been shut down" do
      subject.shutdown
      expect { subject.get { nil } }.to raise_error(Celluloid::NotActive)
    end
  end

  describe "#put" do
    it "kills the thread immediately instead of pooling it once max_idle is reached" do
      subject.max_idle = 0
      queue = Queue.new
      subject.get { queue.pop }
      Specs.sleep_and_wait_until { subject.busy? }

      queue << nil
      Specs.sleep_and_wait_until { subject.group.empty? }

      expect(subject.idle_size).to eq 0
      expect(subject.busy_size).to eq 0
    end

    it "cleans thread locals before returning a thread to the idle pool" do
      queue = Queue.new
      thread = subject.get do
        Thread.current[:foo] = :bar
        queue.pop
      end

      queue << nil
      Specs.sleep_and_wait_until { subject.idle? }

      expect(thread[:foo]).to be_nil
      expect(thread[:celluloid_queue]).not_to be_nil
    end
  end

  describe "#shutdown" do
    it "kills pooled threads and resets the busy/idle counters" do
      queue = Queue.new
      subject.get { queue.pop }
      Specs.sleep_and_wait_until { subject.busy? }

      subject.shutdown

      expect(subject.active?).to eq false
      expect(subject.busy_size).to eq 0
      expect(subject.idle_size).to eq 0
      expect(subject.group).to be_empty
    end

    it "finalizes the pool so no further threads are kept idle" do
      subject.shutdown
      expect(subject.max_idle).to eq 0
    end
  end

  context "when a thread raises while running work" do
    before { allow(logger).to receive(:crash) }

    it "logs the crash and returns the thread to the idle pool" do
      busy_queue = Queue.new
      wait_queue = Queue.new

      expect(logger).to receive(:crash).with("thread crashed", StandardError)

      subject.get do
        busy_queue << nil
        wait_queue.pop
        raise StandardError, "boom"
      end

      busy_queue.pop
      wait_queue << nil
      Specs.sleep_and_wait_until { subject.idle? }
    end
  end
end
