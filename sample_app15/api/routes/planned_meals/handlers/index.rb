# frozen_string_literal: true

module SampleApp15
  # Formats index responses for planned meals.
  class PlannedMealsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
