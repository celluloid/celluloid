RSpec.describe Celluloid::Actor, actor_system: :global do
  let(:logger) { Specs::FakeLogger.current }

  describe ".call" do
    it "invokes a method on the actor at the given mailbox synchronously" do
      actor = CallExampleActor.new
      expect(Celluloid::Actor.call(actor.mailbox, :actual_method)).to be_nil
    end
  end

  describe ".async" do
    it "invokes a method on the actor at the given mailbox asynchronously" do
      klass = Class.new do
        include Celluloid
        attr_reader :called

        def mark_called
          @called = true
        end
      end
      actor = klass.new
      Celluloid::Actor.async(actor.mailbox, :mark_called)
      Specs.sleep_and_wait_until { actor.called }
      expect(actor.called).to be_truthy
    end
  end

  describe ".future" do
    it "invokes a method on the actor at the given mailbox, returning a Future" do
      actor = CallExampleActor.new
      future = Celluloid::Actor.future(actor.mailbox, :actual_method)
      expect(future).to be_a(Celluloid::Future)
      expect(future.value).to be_nil
    end
  end

  describe ".all" do
    it "returns every currently running actor" do
      actor = CallExampleActor.new
      expect(Celluloid::Actor.all).to include(actor)
    end
  end

  context "when the underlying mailbox raises MailboxDead" do
    it "stops the actor's run loop" do
      klass = Class.new do
        include Celluloid
        def kill_my_own_mailbox
          Thread.current[:celluloid_actor].mailbox.shutdown
        end
      end
      actor = klass.new
      allow(logger).to receive(:crash).with("CLEANUP CRASHED!", Celluloid::MailboxDead)
      actor.async.kill_my_own_mailbox
      Specs.sleep_and_wait_until { !actor.alive? }
      expect(actor).not_to be_alive
    end
  end

  context "when the underlying mailbox raises MailboxShutdown" do
    it "stops the actor's run loop" do
      # No mailbox shipped with Celluloid raises MailboxShutdown itself; it exists
      # for custom mailbox_class implementations to signal a graceful stop.
      shutdown_mailbox_class = Class.new(Celluloid::Mailbox) do
        def check(*args)
          @shutdown_calls ||= 0
          @shutdown_calls += 1
          return super if @shutdown_calls == 1
          raise Celluloid::MailboxShutdown, "forced shutdown"
        end
      end

      klass = Class.new do
        include Celluloid
        mailbox_class shutdown_mailbox_class
      end
      actor = klass.new
      Specs.sleep_and_wait_until { !actor.alive? }
      expect(actor).not_to be_alive
    end
  end

  describe "#linking_request" do
    it "queues unrelated system events and redelivers them once linking succeeds" do
      klass = Class.new do
        include Celluloid
        def link_to(target)
          own_actor = Thread.current[:celluloid_actor]
          own_actor.mailbox << Celluloid::NamingRequest.new(:decoy)
          Celluloid::Actor.link(target)
        end

        def my_name
          Celluloid::Actor.registered_name
        end
      end

      a = klass.new
      b = klass.new
      a.link_to(b)
      Specs.sleep_and_wait_until { a.my_name == :decoy }
      expect(a.my_name).to eq(:decoy)
    end

    it "raises TaskTimeout when linking is never acknowledged" do
      stub_const("Celluloid::LINKING_TIMEOUT", 0.2)
      klass = Class.new do
        include Celluloid
        def link_to(target)
          Celluloid::Actor.link(target)
        end
      end

      # A target whose #inspect doesn't recurse back into the calling actor
      target = Object.new
      def target.mailbox
        @mailbox ||= Celluloid::Mailbox.new
      end

      def target.inspect
        "#<FakeLinkTarget>"
      end

      a = klass.new
      allow(logger).to receive(:crash).with("Actor crashed!", Celluloid::TaskTimeout)
      expect { a.link_to(target) }.to raise_exception(Celluloid::TaskTimeout, /linking timeout/)
    end

    # linking_request's final `else raise "Unexpected message type..."` branch
    # is defensive: @mailbox.receive(remaining) either raises TaskTimeout
    # (rescued above it) or returns a message that satisfies the receive
    # filter (a matching LinkingResponse) or is a SystemEvent (handled by the
    # elsif above), so there's no message value that reaches the else branch
    # in practice. Left uncovered as unreachable given Mailbox#receive's
    # semantics.
  end

  describe "#receive" do
    it "handles a system event received while selectively receiving, then keeps waiting" do
      # Outside of exclusive mode, SystemEvents are always claimed first by the
      # actor's generic SystemEvent handler (registered in Actor#initialize),
      # so they never reach Actor#receive's own loop. In exclusive mode,
      # Internals::Receivers#receive bypasses that and reads the mailbox
      # directly, which is the path that can hand #receive a SystemEvent.
      klass = Class.new do
        include Celluloid
        def wait_for_message
          exclusive { receive { |m| m == :the_one } }
        end
      end
      actor = klass.new
      future = actor.future(:wait_for_message)
      sleep Specs::TIMER_QUANTUM * 2 # let the task reach the blocking receive
      actor.mailbox << Celluloid::NamingRequest.new(:decoy)
      actor.mailbox << :the_one
      expect(future.value).to eq(:the_one)
    end
  end

  describe "#handle_crash" do
    it "logs a secondary crash if crash-handling itself raises" do
      raw_actor = Celluloid::Actor.new(Object.new, actor_system: Celluloid.actor_system)
      allow(logger).to receive(:crash).with("Actor crashed!", RuntimeError)
      expect(logger).to receive(:crash).with("Actor#handle_crash CRASHED!", instance_of(NoMethodError))
      raw_actor.handle_crash(RuntimeError.new("boom"))
    end
  end

  describe "#cleanup" do
    it "logs if cleaning up after an exit itself raises" do
      raw_actor = Celluloid::Actor.new(Object.new, actor_system: Celluloid.actor_system)
      bad_mailbox = Celluloid::Mailbox.new
      def bad_mailbox.alive?
        raise "kaboom"
      end
      raw_actor.links << Struct.new(:mailbox).new(bad_mailbox)

      expect(logger).to receive(:crash).with("CLEANUP CRASHED!", instance_of(RuntimeError))
      raw_actor.cleanup(Celluloid::ExitEvent.new(:someone))
    end
  end
end
