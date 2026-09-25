# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp14
  # Opening hours operations for booking.
  module Booking
    def self.validate_opening_hours!(hours, old)
      valid = valid_weekdays?(hours) && hours.all? { |hour| valid_opening_hour?(hour) }
      raise MK::ValidationError, 'Provide at most one opening interval for each weekday' unless valid
      return if old.empty?

      # Changing hours must preserve every existing future reservation.
      DB[:bookings].where(resource_id: old[:id], status: 'confirmed').where { ends_at > Time.now.utc }.each do |booking|
        validate_reserved_hours!(booking, hours)
      end
    end

    def self.valid_opening_hour?(hour)
      return false unless hour.is_a?(Hash) && %w[weekday opens closes].all? { |key| hour[key].is_a?(Integer) }

      (0..6).cover?(hour['weekday']) && valid_opening_interval?(hour['opens'], hour['closes'])
    end

    def self.valid_opening_interval?(first, last)
      (0..1439).cover?(first) && (1..1440).cover?(last) && first < last && (first % 15).zero? && (last % 15).zero?
    end

    def self.validate_reserved_hours!(booking, hours)
      first = ZONE.to_local(booking[:starts_at])
      last = ZONE.to_local(booking[:ends_at])
      hour = hours.find { |entry| entry['weekday'] == first.wday }
      return if hour && first.hour * 60 + first.min >= hour['opens'] && last.hour * 60 + last.min <= hour['closes']

      raise MK::Conflict, 'Cancel affected reservations before changing opening hours'
    end

    def self.valid_weekdays?(hours)
      hours.size <= 7 && hours.map { |hour| hour.is_a?(Hash) ? hour['weekday'] : nil }.uniq.size == hours.size
    end
  end
end
