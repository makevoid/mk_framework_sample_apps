# frozen_string_literal: true

module SampleApp18
  # Formats index responses for releases.
  class ReleasesIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
