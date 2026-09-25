# frozen_string_literal: true

module SampleApp11
  # Formats create responses for applications.
  class ApplicationsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      model
    end
  end
end
