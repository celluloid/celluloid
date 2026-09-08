# set logger early on
require "celluloid/internals/logger"

RSpec.describe Celluloid::Group do
  subject { described_class.new }

  describe "#initialize" do
    it "starts out active with an empty group" do
      expect(subject.active?).to eq true
      expect(subject.group).to eq []
    end
  end

  describe "#assert_active" do
    it "does not raise while the group is active" do
      expect { subject.assert_active }.not_to raise_error
    end

    it "raises Celluloid::NotActive once the group is no longer active" do
      subject.instance_variable_set(:@running, false)
      expect { subject.assert_active }.to raise_error(Celluloid::NotActive)
    end
  end

  describe "#assert_inactive" do
    it "does nothing once the group is no longer active" do
      subject.instance_variable_set(:@running, false)
      expect { subject.assert_inactive }.not_to raise_error
    end

    if RUBY_PLATFORM == "java"
      it "logs a warning instead of raising on JRuby" do
        expect(Celluloid::Internals::Logger).to receive(:warn).with("Group is still active")
        subject.assert_inactive
      end
    else
      it "raises Celluloid::StillActive while the group is still active" do
        expect { subject.assert_inactive }.to raise_error(Celluloid::StillActive)
      end
    end
  end

  describe "#each and #to_a" do
    it "yields every thread currently tracked by the group" do
      thread = Thread.new { sleep }
      subject.group << thread

      yielded = []
      subject.each { |t| yielded << t }
      expect(yielded).to eq [thread]
    ensure
      thread.kill
    end

    it "returns an empty array once the process has forked" do
      allow(subject).to receive(:forked?).and_return(true)
      expect(subject.to_a).to eq []
    end
  end

  describe "#forked?" do
    it "is false while the pid matches the one recorded at creation" do
      expect(subject.forked?).to eq false
    end

    it "is true once the current pid differs from the one recorded at creation" do
      subject.instance_variable_set(:@pid, Process.pid + 1)
      expect(subject.forked?).to eq true
    end
  end

  describe "#purge" do
    it "removes and kills the given thread" do
      thread = Thread.new { sleep }
      subject.group << thread

      subject.purge(thread)

      expect(subject.group).not_to include(thread)
      Specs.sleep_and_wait_until { !thread.alive? }
    end

    it "swallows errors raised while killing the thread" do
      expect { subject.purge(nil) }.not_to raise_error
    end
  end

  describe "#each_actor" do
    it "only yields threads playing the actor role" do
      actor_thread = Thread.new { sleep }
      actor_thread[:celluloid_role] = :actor
      other_thread = Thread.new { sleep }

      subject.group << actor_thread << other_thread

      actors = []
      subject.each_actor { |t| actors << t }

      expect(actors).to eq [actor_thread]
    ensure
      actor_thread.kill
      other_thread.kill
    end
  end

  describe "#active?" do
    it "reflects whether the group is still running" do
      expect(subject.active?).to eq true
      subject.instance_variable_set(:@running, false)
      expect(subject.active?).to eq false
    end
  end

  describe "#get" do
    it "raises NotImplementedError" do
      expect { subject.get }.to raise_error(NotImplementedError)
    end
  end

  describe "#create" do
    it "raises NotImplementedError" do
      expect { subject.create }.to raise_error(NotImplementedError)
    end
  end

  describe "#shutdown" do
    it "raises NotImplementedError" do
      expect { subject.shutdown }.to raise_error(NotImplementedError)
    end
  end
end
