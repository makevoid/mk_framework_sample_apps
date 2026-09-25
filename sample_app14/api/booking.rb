# frozen_string_literal: true

require 'time'
require 'date'
require 'tzinfo'
module SampleApp14
  # Manages resources, availability, and local reservations.
  module Booking
    ZONE = TZInfo::Timezone.get('Europe/Zurich')
    KINDS = %w[meeting podcast photo equipment].freeze
    def self.id(request) = Integer(request.path_params.fetch(:id))

    def self.date(value)
      raise MK::BadRequest, 'Use a date in YYYY-MM-DD format' unless /\A\d{4}-\d{2}-\d{2}\z/.match?(value.to_s)

      Date.iso8601(value)
    rescue Date::Error
      raise MK::BadRequest, 'Choose a valid date'
    end

    def self.local_time(day, minutes)
      ZONE.local_to_utc(Time.utc(day.year, day.month, day.day) + minutes * 60)
    rescue TZInfo::AmbiguousTime, TZInfo::PeriodNotFound
      raise MK::ValidationError, 'This time changes with daylight saving. Choose a different time.'
    end

    def self.interval(input, future: true)
      day = date(input.fetch(:date, ''))
      times = [:start_time, :end_time].map { |key| time_minutes(input.fetch(key, '')) }
      raise MK::ValidationError, 'End must follow start on the same day (15 minutes to 12 hours)' unless (15..720).cover?(times[1] - times[0])

      first, last = times.map { |minutes| local_time(day, minutes) }
      validate_future!(first) if future
      [day, times, first, last]
    end

    def self.time_minutes(text)
      raise MK::ValidationError, 'Use quarter-hour times in HH:MM format' unless /\A(?:[01]\d|2[0-3]):(?:00|15|30|45)\z/.match?(text)

      hour, minute = text.split(':').map(&:to_i)
      hour * 60 + minute
    end

    def self.validate_future!(first)
      return if first > Time.now.utc && first <= Time.now.utc + 366 * 86_400

      raise MK::ValidationError, 'Choose a future time within the next 365 days'
    end

    def self.overlaps(dataset, first, last)
      dataset.where { (starts_at < last) & (ends_at > first) }
    end

    def self.check_free!(resource_id, first, last)
      conflict = overlaps(DB[:bookings].where(resource_id: resource_id, status: 'confirmed'), first,
                          last).any? || overlaps(DB[:blocks].where(resource_id: resource_id), first, last).any?
      raise MK::Conflict, 'That time is no longer available. Choose another interval.' if conflict
    end

    def self.resource_record(resource_id, include_inactive: false)
      dataset = DB[:resources]
      dataset = dataset.where(active: true) unless include_inactive
      dataset[id: resource_id] or raise MK::NotFound, 'Resource not found'
    end

    def self.serialize_resource(row)
      row.merge(opening_hours: DB[:opening_hours].where(resource_id: row[:id]).order(:weekday).all)
    end

    def self.list(request)
      input = request.input.permit(q: String, kind: String, limit: [String, Integer], offset: [String, Integer])
      ds = DB[:resources].where(active: true)
      ds = ds.where(kind: input[:kind]) if input[:kind] && !input[:kind].empty?
      q = input.fetch(:q, '').strip[0, 100]
      ds = ds.where(Sequel.ilike(:name, "%#{ds.escape_like(q)}%")) unless q.empty?
      page = request.page
      { resources: ds.order(:id).limit(page[:limit], page[:offset]).all.map { |x| serialize_resource(x) }, total: ds.count, timezone: ZONE.identifier }
    end

    def self.show(request) = { resource: serialize_resource(resource_record(id(request))), timezone: ZONE.identifier }

    def self.catalog(request)
      user = Auth.user(request)
      { timezone: ZONE.identifier, today: ZONE.to_local(Time.now.utc).to_date.to_s, kinds: KINDS, resources: if user && user[:role] == 'admin'
                                                                                                               DB[:resources].order(:id).all.map do |x|
                                                                                                                 serialize_resource(x)
                                                                                                               end
                                                                                                             else
                                                                                                               []
                                                                                                             end }
    end
  end
end

require_relative 'booking/availability'
require_relative 'booking/reservations'
require_relative 'booking/resource_writes'
require_relative 'booking/opening_hours'
require_relative 'booking/maintenance'
