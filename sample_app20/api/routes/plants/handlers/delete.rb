# frozen_string_literal: true

module SampleApp20
  # Formats delete responses for plants.
  class PlantsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
