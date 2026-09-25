# frozen_string_literal: true

module SampleApp20
  # Formats create responses for growth entries.
  class GrowthEntriesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
