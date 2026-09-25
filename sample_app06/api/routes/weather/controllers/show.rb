# frozen_string_literal: true

require 'json'
require 'excon'

module SampleApp6
  # Handles weather requests for the show action.
  class WeatherShowController < MK::Controller
    route do |r|
      location = r.path_params.fetch(:location)
      raise MK::BadRequest, 'Location is too long' if location.length > 100

      weather = Weather.where(location: location).first
      if weather && weather.fetched_at > Time.now - 3600
        weather
      else
        key = App.api_key
        r.halt(503, { error: 'Weather service is not configured' }) if key.nil? || key.empty?
        data = fetch_weather_data(location, key)
        now = Time.now
        # One atomic upsert avoids duplicate cache rows under concurrent requests.
        Weather.dataset.insert_conflict(target: :location, update: { data: data, fetched_at: now })
               .insert(location: location, data: data, fetched_at: now)
        Weather.where(location: location).first
      end
    end

    private

    def fetch_weather_data(location, key)
      response = Excon.get('https://api.openweathermap.org/data/2.5/forecast', query: { q: location, appid: key, units: 'metric' },
                                                                               connect_timeout: 3, read_timeout: 5, write_timeout: 5)
      raise MK::NotFound, 'Location not found' if response.status == 404
      raise MK::BadGateway unless response.status == 200

      data = JSON.parse(response.body)
      raise MK::BadGateway unless valid_forecast?(data)

      response.body
    rescue Excon::Error, JSON::ParserError
      raise MK::BadGateway
    end

    def valid_forecast?(data)
      return false unless data.is_a?(Hash) && data['list'].is_a?(Array)

      data['list'].all? { |period| valid_period?(period) }
    end

    def valid_period?(period)
      period.is_a?(Hash) && period['dt'].is_a?(Numeric) && numeric_fields?(period['main'], %w[temp feels_like humidity]) &&
        numeric_fields?(period['wind'], %w[speed deg]) && valid_conditions?(period['weather'])
    end

    def numeric_fields?(value, fields)
      value.is_a?(Hash) && fields.all? { |field| value[field].is_a?(Numeric) }
    end

    def valid_conditions?(weather)
      weather.is_a?(Array) && weather.first.is_a?(Hash) && %w[main description icon].all? { |field| weather.first[field].is_a?(String) }
    end
  end
end
