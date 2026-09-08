module Celluloid
  # Wraps all events and context for a single incident.
  class Incident
    # The process id the incident occurred in.
    attr_accessor :pid
    # The events collected for this incident, and the event that triggered it (if any).
    attr_accessor :events, :triggering_event

    # Create a new Incident from a list of events and the event that triggered it.
    def initialize(events, triggering_event = nil)
      @events = events
      @triggering_event = triggering_event
      @pid = $PROCESS_ID
    end

    # Merge two incidents together. This may be useful if two incidents occur at the same time.
    def merge(*other_incidents)
      merged_events = other_incidents.flatten.inject(events) do |events, incident|
        events += incident.events
      end
      Incident.new(merged_events.sort, triggering_event)
    end
  end
end
