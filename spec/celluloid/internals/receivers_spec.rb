RSpec.describe Celluloid::Internals::Receivers, actor_system: :global do
  class ReceiversTestActor
    include Celluloid

    def receive_message(timeout = nil)
      receive(timeout)
    end

    def receive_yep
      receive { |msg| msg == :yep }
    end

    def receive_while_exclusive
      exclusive { receive }
    end
  end

  let(:actor) { ReceiversTestActor.new }
  after { actor.terminate if actor.alive? }

  it "receives a message sent to the actor's mailbox" do
    # Queue up the receive call first so the actor is already waiting by
    # the time the raw message is pushed; otherwise the actor's own run
    # loop would just discard the message as unhandled.
    future = actor.future.receive_message
    actor.mailbox << :ohai
    expect(future.value).to eq(:ohai)
  end

  it "selectively receives messages matching a block defined on the receiver" do
    future = actor.future.receive_yep
    actor.mailbox << :nope
    actor.mailbox << :yep
    expect(future.value).to eq(:yep)
  end

  it "delegates straight to the mailbox while running exclusively" do
    future = actor.future.receive_while_exclusive
    actor.mailbox << :exclusive_message
    expect(future.value).to eq(:exclusive_message)
  end
end
