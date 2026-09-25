# frozen_string_literal: true

module SampleApp15
  # Formats update responses for recipes.
  class RecipesUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
