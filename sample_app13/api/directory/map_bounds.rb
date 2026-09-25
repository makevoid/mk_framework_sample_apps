# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp13
  # Map bounds operations for directory.
  module Directory
    def self.filter_bounds(scope, input)
      keys = [:west, :south, :east, :north]
      return scope unless keys.any? { |key| input.key?(key) }
      raise MK::BadRequest, 'Provide all four map bounds' unless keys.all? { |key| input.key?(key) }

      west, south, east, north = map_bounds(input, keys)
      scope = scope.where(latitude: south..north)
      west <= east ? scope.where(longitude: west..east) : scope.where((Sequel[:longitude] >= west) | (Sequel[:longitude] <= east))
    end

    def self.map_bounds(input, keys)
      values = keys.map { |key| Float(input[key]) }
      west, south, east, north = values
      valid = valid_coordinate?(west, -180..180) && valid_coordinate?(east, -180..180)
      valid &&= valid_latitude_bounds?(south, north)
      raise MK::BadRequest, 'Invalid map bounds' unless valid

      values
    rescue ArgumentError, TypeError
      raise MK::BadRequest, 'Map bounds must be numbers'
    end

    def self.valid_coordinate?(value, range)
      value.is_a?(Numeric) && value.finite? && range.cover?(value)
    end

    def self.valid_latitude_bounds?(south, north)
      valid_coordinate?(south, -90..90) && valid_coordinate?(north, -90..90) && south <= north
    end
  end
end
