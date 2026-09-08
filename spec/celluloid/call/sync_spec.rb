RSpec.describe Celluloid::Call::Sync, actor_system: :global do
  describe "#cleanup" do
    it "responds to the sender with a DeadActorError describing the abandoned call" do
      mailbox = Celluloid::Mailbox.new
      call = Celluloid::Call::Sync.new(mailbox, :some_method, [])
      call.cleanup

      response = mailbox.receive
      expect(response).to be_a(Celluloid::Internals::Response::Error)
      expect { response.value }.to raise_error(Celluloid::DeadActorError, /some_method/)
    end
  end

  describe "#wait" do
    it "handles system events that arrive while waiting for a response in exclusive mode" do
      receiver_class = Class.new do
        include Celluloid
        def pong
          :pong
        end
      end
      sender_class = Class.new do
        include Celluloid
        def call_exclusively(receiver)
          exclusive do
            Thread.current[:celluloid_actor].mailbox << Celluloid::NamingRequest.new(:decoy)
            receiver.pong
          end
        end
      end
      receiver = receiver_class.new
      sender = sender_class.new

      expect(sender.call_exclusively(receiver)).to eq(:pong)
    end
  end
end
