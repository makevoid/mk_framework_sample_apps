# frozen_string_literal: true

module SampleApp19
  # Formats index responses for entries.
  class EntriesIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
