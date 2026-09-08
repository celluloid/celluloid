RSpec.describe Celluloid::SystemEvent, actor_system: :global do
  let(:logger) { Specs::FakeLogger.current }

  class SystemEventTestActor
    include Celluloid
  end

  it "crashes the actor when an unhandled system event is delivered" do
    # NOTE: Celluloid::LinkingResponse never registers a `handler do..end`
    # block of its own (unlike LinkingRequest); it's normally consumed
    # directly out of the mailbox by Actor#linking_request. Delivering one
    # with no pending link request exercises the "no handler registered"
    # branch of Actor#handle_system_event, which itself references an
    # undefined `message` local (existing bug, not fixed here since this
    # spec only covers lib/celluloid/system_events.rb).
    allow(logger).to receive(:crash).with("Actor crashed!", an_instance_of(NameError))

    actor = SystemEventTestActor.new
    actor.mailbox << Celluloid::LinkingResponse.new(actor, :link)

    Specs.sleep_and_wait_until { !actor.alive? }
  end
end
