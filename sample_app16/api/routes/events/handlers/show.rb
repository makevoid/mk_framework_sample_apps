# frozen_string_literal: true

module SampleApp16
  # Formats show responses for events.
  class EventsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
