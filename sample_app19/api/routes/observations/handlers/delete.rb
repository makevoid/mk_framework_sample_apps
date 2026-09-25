# frozen_string_literal: true

module SampleApp19
  # Formats delete responses for observations.
  class ObservationsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
