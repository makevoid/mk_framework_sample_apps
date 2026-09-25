# frozen_string_literal: true

module SampleApp20
  # Formats show responses for plants.
  class PlantsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
