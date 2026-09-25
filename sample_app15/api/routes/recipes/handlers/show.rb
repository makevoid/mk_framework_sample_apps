# frozen_string_literal: true

module SampleApp15
  # Formats show responses for recipes.
  class RecipesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
