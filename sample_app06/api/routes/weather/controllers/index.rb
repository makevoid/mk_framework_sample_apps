# frozen_string_literal: true

module SampleApp6
  # Handles weather requests for the index action.
  class WeatherIndexController < MK::Controller
    route do |r|
      page = r.page
      Weather.order(:id).limit(page[:limit], page[:offset]).all
    end
  end
end
