# frozen_string_literal: true

module SampleApp15
  # Formats create responses for planned meals.
  class PlannedMealsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
