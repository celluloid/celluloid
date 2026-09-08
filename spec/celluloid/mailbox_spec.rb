RSpec.describe Celluloid::Mailbox do
  it_behaves_like "a Celluloid Mailbox"

  # A mutex stand-in that raises when unlocked, letting us exercise the
  # defensive `@mutex.unlock rescue nil` guards found around every
  # critical section in Mailbox.
  let(:unlockable_mutex) do
    Class.new do
      def lock; end

      def unlock
        raise ThreadError, "Attempt to unlock a mutex which is not locked"
      end
    end.new
  end

  it "swallows errors raised while unlocking after enqueuing a message" do
    subject.instance_variable_set(:@mutex, unlockable_mutex)
    expect { subject << :hello }.not_to raise_error
  end

  it "swallows errors raised while unlocking after a check" do
    subject << :hello
    subject.instance_variable_set(:@mutex, unlockable_mutex)
    expect { subject.check }.not_to raise_error
  end

  it "swallows errors raised while unlocking during shutdown" do
    subject.instance_variable_set(:@mutex, unlockable_mutex)
    expect { subject.shutdown }.not_to raise_error
  end

  it "inspects its contents" do
    subject << :hello
    expect(subject.inspect).to eq("#<Celluloid::Mailbox:#{subject.object_id.to_s(16)} @messages=[:hello]>")
    subject.shutdown
  end
end
