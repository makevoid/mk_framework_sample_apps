# frozen_string_literal: true

module SampleApp12
  # Handles reports requests for the update action.
  class ReportsUpdateController < MK::Controller
    route do |r|
      Market.reports(r, :update)
    end
  end
end
