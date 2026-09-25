# frozen_string_literal: true

module SampleApp12
  # Handles reports requests for the create action.
  class ReportsCreateController < MK::Controller
    route do |r|
      Market.reports(r, :create)
    end
  end
end
