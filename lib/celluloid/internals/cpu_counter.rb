module Celluloid
  module Internals
    # Determine the number of CPU cores available on this machine
    module CPUCounter
      class << self
        # Number of CPU cores on this machine (memoized)
        def cores
          @cores ||= count_cores
        end

        # Try each detection strategy in turn, falling back to 1 core
        def count_cores
          from_result(from_env || from_sysdev || from_java || from_proc || from_win32ole || from_sysctl) || 1
        end

        # Try to determine core count from the NUMBER_OF_PROCESSORS env var
        def from_env
          result = ENV["NUMBER_OF_PROCESSORS"]
          result if result && !result.empty?
        rescue
        end

        # Try to determine core count from sysfs (Linux)
        def from_sysdev
          ::IO.read("/sys/devices/system/cpu/present").split("-").last.to_i + 1
        rescue Errno::ENOENT
          begin
            result = Dir["/sys/devices/system/cpu/cpu*"].count { |n| n =~ /cpu\d+/ }
            result unless result.zero?
          rescue
          end
        rescue
        end

        # Try to determine core count via JRuby's Java runtime
        def from_java
          Java::Java.lang.Runtime.getRuntime.availableProcessors if defined? Java::Java
        rescue
        end

        # Try to determine core count from /proc/cpuinfo (Linux)
        def from_proc
          File.read("/proc/cpuinfo").scan(/^processor\s*:/).size if File.exist?("/proc/cpuinfo")
        rescue
        end

        # Try to determine core count via Windows' WIN32OLE
        def from_win32ole
          require "win32ole"
          WIN32OLE.connect("winmgmts://").ExecQuery("select * from Win32_ComputerSystem").NumberOfProcessors
        rescue LoadError
        rescue
        end

        # Try to determine core count via the sysctl command (BSD/macOS)
        def from_sysctl
          Integer `sysctl -n hw.ncpu 2>/dev/null`
        rescue
        end

        # Coerce a raw detection result into a positive integer, or nil if invalid
        def from_result(result)
          if result
            i = Integer(result.to_s[/\d+/], 10)
            i if i > 0
          end
        rescue
        end
      end
    end
  end
end
