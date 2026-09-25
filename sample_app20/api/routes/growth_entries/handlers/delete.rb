# frozen_string_literal: true

module SampleApp20
  # Formats delete responses for growth entries.
  class GrowthEntriesDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
