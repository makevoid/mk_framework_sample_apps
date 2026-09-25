# frozen_string_literal: true

module SampleApp16
  # Formats index responses for manage events.
  class ManageEventsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
