# frozen_string_literal: true

module SampleApp19
  # Formats update responses for observations.
  class ObservationsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
