# frozen_string_literal: true

module SampleApp20
  # Handles care logs requests for the delete action.
  class CareLogsDeleteController < MK::Controller
    route do |r|
      Domain.care_logs_delete(r)
    end
  end
end
