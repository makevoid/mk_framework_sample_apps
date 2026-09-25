# frozen_string_literal: true

module SampleApp16
  # Formats update responses for manage events.
  class ManageEventsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
