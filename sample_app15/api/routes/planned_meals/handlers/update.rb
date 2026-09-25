# frozen_string_literal: true

module SampleApp15
  # Formats update responses for planned meals.
  class PlannedMealsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
