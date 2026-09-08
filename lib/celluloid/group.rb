module Celluloid
  # Base class for tracking the threads (actors, pools, etc) Celluloid spins
  # up. Concrete subclasses (Spawner, Pool) decide how threads are created
  class Group
    attr_accessor :group

    def initialize
      @pid = $PROCESS_ID
      @mutex = Mutex.new
      @group = []
      @running = true
    end

    # Raise unless the group is still active
    def assert_active
      raise Celluloid::NotActive unless active?
    end

    # Raise (or warn on JRuby) if the group is still active
    def assert_inactive
      return unless active?
      if RUBY_PLATFORM == "java"
        Internals::Logger.warn "Group is still active"
      else
        raise Celluloid::StillActive
      end
    end

    # Iterate over every thread currently tracked by the group
    def each(&block)
      to_a.each(&block)
    end

    # Has the process forked since this group was created?
    def forked?
      @pid != $PROCESS_ID
    end

    # A snapshot copy of the threads tracked by the group
    def to_a
      return [] if forked?
      res = nil
      @mutex.synchronize { res = @group.dup }
      res
    end

    # Remove and forcibly kill the given thread
    def purge(thread)
      @mutex.synchronize do
        @group.delete(thread)
        begin
          thread.kill
        rescue
          nil
        end
      end
    end

    # Iterate over only the threads playing the actor role
    def each_actor(&block)
      to_a.lazy.select { |t| t[:celluloid_role] == :actor }.each(&block)
    end

    # Is the group still accepting work?
    def active?
      @running
    end

    # Obtain a thread to run the given work, implemented by subclasses
    def get
      raise NotImplementedError
    end

    # Create a new thread tracked by this group, implemented by subclasses
    def create
      raise NotImplementedError
    end

    # Stop tracking and kill all threads, implemented by subclasses
    def shutdown
      raise NotImplementedError
    end
  end
end
