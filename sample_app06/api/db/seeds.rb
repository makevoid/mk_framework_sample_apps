# frozen_string_literal: true

require 'json'

module SampleApp6
  module DemoForecast
    def self.periods(now, place, changes)
      changes.each_with_index.map do |change, index|
        temperature = 17 + place * 3 + change
        { dt: now.to_i + index * 10_800, main: { temp: temperature, feels_like: temperature - 1, humidity: 58 + index },
          wind: { speed: 2.5, deg: 130 }, weather: [{ main: 'Clouds', description: 'Demo forecast · scattered clouds', icon: '03d' }] }
      end
    end
  end

  if Weather.count.positive?
    puts 'Existing forecasts found; left unchanged.'
  else
    fixtures = JSON.parse(File.read(File.join(__dir__, 'seeds.json')))
    now = Time.now
    DB.transaction do
      fixtures.fetch('locations').each_with_index do |location, place|
        periods = DemoForecast.periods(now, place, fixtures.fetch('temperature_changes'))
        Weather.create(location: location, data: JSON.generate(list: periods), fetched_at: now)
      end
    end
    puts 'Seeded illustrative demo weather, cached for one hour. Live uncached requests require OPENWEATHERMAP_API_KEY.'
  end
end
