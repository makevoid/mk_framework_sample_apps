# frozen_string_literal: true

module SampleApp16
  # Formats index responses for attendees.
  class AttendeesIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
