# frozen_string_literal: true

module SampleApp10
  # Handles uploads requests for the create action.
  class UploadsCreateController < MK::Controller
    route do |r|
      UploadStore.save(r.input)
    end
  end
end
