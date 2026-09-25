# frozen_string_literal: true

module SampleApp18
  # Formats show responses for releases.
  class ReleasesShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
