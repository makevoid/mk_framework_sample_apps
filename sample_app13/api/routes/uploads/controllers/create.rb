# frozen_string_literal: true

module SampleApp13
  # Handles uploads requests for the create action.
  class UploadsCreateController < MK::Controller
    route do |r|
      UploadStore.save(r.input, Auth.require_user!(r))
    end
  end
end
