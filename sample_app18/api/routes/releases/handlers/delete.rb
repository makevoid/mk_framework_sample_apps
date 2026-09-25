# frozen_string_literal: true

module SampleApp18
  # Formats delete responses for releases.
  class ReleasesDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
