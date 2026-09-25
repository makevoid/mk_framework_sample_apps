# frozen_string_literal: true

module SampleApp11
  # Handles uploads requests for the create action.
  class UploadsCreateController < MK::Controller
    route do |r|
      Auth.require_user!(r, 'employer', 'admin')
      UploadStore.save(r.input)
    end
  end
end
