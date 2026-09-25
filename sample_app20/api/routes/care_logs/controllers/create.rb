# frozen_string_literal: true

module SampleApp20
  # Handles care logs requests for the create action.
  class CareLogsCreateController < MK::Controller
    route do |r|
      Domain.care_logs_create(r)
    end
  end
end
