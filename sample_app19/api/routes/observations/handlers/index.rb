# frozen_string_literal: true

module SampleApp19
  # Formats index responses for observations.
  class ObservationsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
