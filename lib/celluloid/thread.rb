module Celluloid
  # A Thread subclass tagged with Celluloid-specific state (actor, task,
  # mailbox, etc), stored as fiber-locals so they're reachable from any thread
  class Thread < ::Thread
    # Is this a Celluloid-managed thread? Always true for this subclass
    def celluloid?
      true
    end

    # Is this thread currently busy running an actor/task?
    attr_accessor :busy

    # Obtain the role of this thread
    def role
      self[:celluloid_role]
    end

    # Set the role of this thread (e.g. :actor)
    def role=(role)
      self[:celluloid_role] = role
    end

    # Obtain the Celluloid::Actor object for this thread
    def actor
      self[:celluloid_actor]
    end

    # Obtain the Celluloid task object for this thread
    def task
      self[:celluloid_task]
    end

    # Obtain the Celluloid mailbox for this thread
    def mailbox
      self[:celluloid_mailbox]
    end

    # Obtain the call chain ID for this thread
    def call_chain_id
      self[:celluloid_chain_id]
    end

    # Push a proc onto this thread's work queue, to be run on its own thread
    def <<(proc)
      self[:celluloid_queue] << proc
      self
    end
  end
end
