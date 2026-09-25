# frozen_string_literal: true

module SampleApp16
  # Formats update responses for checkins.
  class CheckinsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
