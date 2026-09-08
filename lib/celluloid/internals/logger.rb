module Celluloid
  module Internals
    module Logger
      # Decorates log messages with a backtrace before forwarding them to Celluloid.logger.
      class WithBacktrace
        # Create a decorator that appends the given backtrace to every message.
        def initialize(backtrace)
          @backtrace = backtrace
        end

        # Send a debug message, with the backtrace appended
        def debug(string)
          Celluloid.logger.debug(decorate(string))
        end

        # Send an info message, with the backtrace appended
        def info(string)
          Celluloid.logger.info(decorate(string))
        end

        # Send a warning message, with the backtrace appended
        def warn(string)
          Celluloid.logger.warn(decorate(string))
        end

        # Send an error message, with the backtrace appended
        def error(string)
          Celluloid.logger.error(decorate(string))
        end

        # Append the backtrace to the given message
        def decorate(string)
          [string, @backtrace].join("\n\t")
        end
      end

      @exception_handlers = []

      module_function

      # Yield a WithBacktrace logger decorated with the given backtrace, if a logger is set
      def with_backtrace(backtrace)
        yield WithBacktrace.new(backtrace) if Celluloid.logger
      end

      # Send a debug message
      def debug(string)
        Celluloid.logger.debug(string) if Celluloid.logger
      end

      # Send a info message
      def info(string)
        Celluloid.logger.info(string) if Celluloid.logger
      end

      # Send a warning message
      def warn(string)
        Celluloid.logger.warn(string) if Celluloid.logger
      end

      # Send an error message
      def error(string)
        Celluloid.logger.error(string) if Celluloid.logger
      end

      # Handle a crash
      def crash(string, exception)
        if Celluloid.log_actor_crashes
          string << "\n" << format_exception(exception)
          error string
        end

        @exception_handlers.each do |handler|
          begin
            handler.call(exception)
          rescue => ex
            error "EXCEPTION HANDLER CRASHED:\n" << format_exception(ex)
          end
        end
      end

      # Define an exception handler
      # NOTE: These should be defined at application start time
      def exception_handler(&block)
        @exception_handlers << block
        nil
      end

      # Format an exception message
      def format_exception(exception)
        str = "#{exception.class}: #{exception}\n\t"
        str << if exception.backtrace
                 exception.backtrace.join("\n\t")
               else
                 "EMPTY BACKTRACE\n\t"
               end
      end

      # return level of logging
      def level
        Celluloid.logger.level if Celluloid.logger
      end
    end
  end
end
