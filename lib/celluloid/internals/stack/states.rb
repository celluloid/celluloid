module Celluloid
  module Internals
    class Stack
      # Shared helper for appending a formatted backtrace to a dump string
      module DisplayBacktrace
        # Append each backtrace line to output, tab-indented and optionally
        # prefixed with indent; falls back to a placeholder if backtrace is nil
        def display_backtrace(backtrace, output, indent = nil)
          backtrace ||= ["EMPTY BACKTRACE"]
          backtrace.each do |line|
            output << indent if indent
            output << "\t" << line << "\n"
          end
          output << "\n\n"
        end
      end

      # Snapshot of a single Celluloid task, as captured by Stack#snapshot_actor
      class TaskState < Struct.new(:task_class, :type, :meta, :status, :backtrace); end

      # Snapshot of the Cell wrapping an actor's subject
      class CellState < Struct.new(:subject_id, :subject_class)
        # Render this cell as a single summary line
        def dump
          "Celluloid::Cell 0x#{subject_id.to_s(16)}: #{subject_class}"
        end
      end

      # Snapshot of a thread that isn't currently playing the actor role
      class ThreadState < Struct.new(:thread_id, :backtrace, :role)
        include DisplayBacktrace
        # Render this thread's id, role and backtrace (if any) as a string
        def dump
          string = ""
          string << "Thread 0x#{thread_id.to_s(16)} (#{role}):\n"
          display_backtrace backtrace, string if backtrace
          string
        end
      end

      # Snapshot of an actor: its cell, status, tasks and optional backtrace
      class ActorState
        include DisplayBacktrace
        attr_accessor :name, :id, :cell
        attr_accessor :status, :tasks
        attr_accessor :backtrace

        # Render this actor's id, cell, state and tasks as a string
        def dump
          string = ""
          string << "Celluloid::Actor 0x#{id.to_s(16)}"
          string << " [#{name}]" if name
          string << "\n"

          if cell
            string << cell.dump
            string << "\n"
          end

          if status == :idle
            string << "State: Idle (waiting for messages)\n"
            display_backtrace backtrace, string if backtrace
          else
            string << "State: Running (executing tasks)\n"
            display_backtrace backtrace, string if backtrace
            string << "\tTasks:\n"

            tasks.each_with_index do |task, i|
              string << "\t  #{i + 1}) #{task.task_class}[#{task.type}]: #{task.status}\n"
              if task.backtrace
                string << "\t      #{task.meta.inspect}\n"
                display_backtrace task.backtrace, string, "\t"
              end
            end
          end
          string << "\n" unless backtrace
          string
        end
      end
    end
  end
end
