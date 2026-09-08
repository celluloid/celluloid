# A proxy which controls the Actor lifecycle
class Celluloid::Proxy::Actor < Celluloid::Proxy::Abstract
  attr_reader :thread, :mailbox

  def initialize(mailbox, thread)
    @mailbox = mailbox
    @thread = thread
  end

  # Inspect the actor's alive/dead state
  def inspect
    # TODO: use a system event to fetch actor state: tasks?
    "#<Celluloid::Proxy::Actor(#{@mailbox.address}) alive>"
  rescue DeadActorError
    "#<Celluloid::Proxy::Actor(#{@mailbox.address}) dead>"
  end

  # Is the associated actor still alive?
  def alive?
    @mailbox.alive?
  end

  # Has the associated actor terminated?
  def dead?
    !alive?
  end

  # Terminate the associated actor
  def terminate
    terminate!
    ::Celluloid::Actor.join(self)
    nil
  end

  # Terminate the associated actor asynchronously
  def terminate!
    ::Kernel.raise ::Celluloid::DeadActorError, "actor already terminated" unless alive?
    @mailbox << ::Celluloid::TerminationRequest.new
  end
end
