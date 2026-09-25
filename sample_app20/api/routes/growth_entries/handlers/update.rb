# frozen_string_literal: true

module SampleApp20
  # Formats update responses for growth entries.
  class GrowthEntriesUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
