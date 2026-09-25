# frozen_string_literal: true

module SampleApp13
  # Formats create responses for submissions.
  class SubmissionsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      model
    end
  end
end
