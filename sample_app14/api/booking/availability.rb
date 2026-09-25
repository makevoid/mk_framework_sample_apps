# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp14
  # Availability operations for booking.
  module Booking
    def self.availability(request)
      input = request.input.permit(date: String, resource_id: [Integer, String])
      day = date(input.fetch(:date, ZONE.to_local(Time.now.utc).to_date.to_s))
      resource_id = selected_resource(input)
      resource_record(resource_id)
      hours = DB[:opening_hours][resource_id: resource_id, weekday: day.wday]
      events = availability_events(resource_id, day)
      slots = availability_slots(hours, day, events)
      { date: day.to_s, timezone: ZONE.identifier, opening: hours, events: events.sort_by { |event| event[:starts_at] }, slots: slots }
    end

    def self.selected_resource(input)
      Integer(input.fetch(:resource_id))
    rescue StandardError
      raise MK::BadRequest, 'Select a resource'
    end

    def self.availability_events(resource_id, day)
      first = local_time(day, 0)
      last = local_time(day + 1, 0)
      booked = overlaps(DB[:bookings].where(resource_id: resource_id, status: 'confirmed'), first, last).all
      blocks = overlaps(DB[:blocks].where(resource_id: resource_id), first, last).all
      booked.map { |row| calendar_event(row, 'booking', 'booked', 'Reserved') } +
        blocks.map { |row| calendar_event(row, 'block', 'maintenance', 'Maintenance') }
    end

    def self.calendar_event(row, prefix, kind, label)
      { id: "#{prefix}-#{row[:id]}", kind: kind, starts_at: row[:starts_at], ends_at: row[:ends_at], label: label }
    end

    def self.availability_slots(hours, day, events)
      return [] unless hours

      (hours[:opens]...hours[:closes]).step(15).filter_map { |minute| availability_slot(day, minute, events) }
    end

    def self.availability_slot(day, minute, events)
      first = local_time(day, minute)
      last = local_time(day, minute + 15)
      free = first > Time.now.utc && events.none? { |event| event[:starts_at] < last && event[:ends_at] > first }
      { id: minute, time: format('%<hour>02d:%<minute>02d', hour: minute / 60, minute: minute % 60), available: free }
    rescue MK::ValidationError
      nil
    end
  end
end
