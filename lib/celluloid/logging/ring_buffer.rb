module Celluloid
  # A fixed-size, thread-safe FIFO buffer. Once full, pushing a new value
  # overwrites the oldest value still in the buffer.
  class RingBuffer
    # Create a new RingBuffer that holds at most `size` values.
    def initialize(size)
      @size = size
      @start = 0
      @count = 0
      @buffer = Array.new(size)
      @mutex = Mutex.new
    end

    # Is the buffer holding as many values as it can?
    def full?
      @count == @size
    end

    # Is the buffer holding no values?
    def empty?
      @count == 0
    end

    # Push a value onto the buffer, overwriting the oldest value if full.
    def push(value)
      @mutex.synchronize do
        stop = (@start + @count) % @size
        @buffer[stop] = value
        if full?
          @start = (@start + 1) % @size
        else
          @count += 1
        end
        value
      end
    end
    alias << push

    # Remove and return the oldest value still in the buffer, or nil if empty.
    def shift
      @mutex.synchronize do
        remove_element
      end
    end

    # Remove and return all values still in the buffer, oldest first.
    def flush
      values = []
      @mutex.synchronize do
        values << remove_element until empty?
      end
      values
    end

    # Discard all values currently in the buffer.
    def clear
      @buffer = Array.new(@size)
      @start = 0
      @count = 0
    end

    private

    # Remove and return the oldest value, or nil if the buffer is empty.
    def remove_element
      return nil if empty?
      value = @buffer[@start]
      @buffer[@start] = nil
      @start = (@start + 1) % @size
      @count -= 1
      value
    end
  end
end
