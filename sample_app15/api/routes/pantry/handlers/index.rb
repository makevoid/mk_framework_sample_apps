# frozen_string_literal: true

module SampleApp15
  # Formats index responses for pantry.
  class PantryIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
