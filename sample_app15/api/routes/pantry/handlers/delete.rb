# frozen_string_literal: true

module SampleApp15
  # Formats delete responses for pantry.
  class PantryDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
