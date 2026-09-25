# frozen_string_literal: true

module SampleApp19
  # Formats show responses for entries.
  class EntriesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
