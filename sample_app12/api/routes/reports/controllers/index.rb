# frozen_string_literal: true

module SampleApp12
  # Handles reports requests for the index action.
  class ReportsIndexController < MK::Controller
    route do |r|
      Market.reports(r, :index)
    end
  end
end
