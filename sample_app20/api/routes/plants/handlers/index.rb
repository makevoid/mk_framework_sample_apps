# frozen_string_literal: true

module SampleApp20
  # Formats index responses for plants.
  class PlantsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
