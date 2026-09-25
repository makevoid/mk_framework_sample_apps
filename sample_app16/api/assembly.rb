# frozen_string_literal: true

require 'time'
require 'date'
require 'json'
module SampleApp16
  # Manages events, workshops, registrations, and attendance.
  module Assembly
    TAGS = %w[technology design repair games].freeze
    def self.id(request) = Integer(request.path_params.fetch(:id))

    def self.text(value, min=1, max=200)
      raise MK::ValidationError, "Enter text of #{min}–#{max} characters" unless value.is_a?(String) && (min..max).cover?(value.strip.length)

      value.strip
    end

    def self.timestamp(value)
      raise MK::ValidationError, 'Choose a date and time with an explicit timezone' unless value.is_a?(String) && /(?:Z|[+-]\d{2}:\d{2})\z/.match?(value)

      Time.iso8601(value).utc
    rescue ArgumentError
      raise MK::ValidationError, 'Choose a valid date and time'
    end

    def self.event(key) = DB[:events][id: key] || (raise MK::NotFound, 'Event not found')

    def self.authorize(request, row)
      user = Auth.require_user!(request, 'organizer', 'admin')
      raise MK::Forbidden, 'Only this organizer can manage the event' unless row[:user_id] == user[:id] || user[:role] == 'admin'

      user
    end

    def self.public_event(key)
      row = event(key)
      raise MK::NotFound, 'Event not found' unless row[:status] == 'published'

      row
    end
  end
end

require_relative 'assembly/queries'
require_relative 'assembly/event_writes'
require_relative 'assembly/speakers'
require_relative 'assembly/workshop_writes'
require_relative 'assembly/registration'
require_relative 'assembly/attendance'
require_relative 'assembly/calendar'
