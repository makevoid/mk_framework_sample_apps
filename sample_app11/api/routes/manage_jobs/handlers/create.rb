# frozen_string_literal: true

module SampleApp11
  # Formats create responses for manage jobs.
  class ManageJobsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      model
    end
  end
end
