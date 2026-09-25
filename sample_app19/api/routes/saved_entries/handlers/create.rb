# frozen_string_literal: true

module SampleApp19
  # Formats create responses for saved entries.
  class SavedEntriesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
