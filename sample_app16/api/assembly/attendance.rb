# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Attendance operations for assembly.
  module Assembly
    def self.attendees(request)
      input = request.input.permit(event_id: [Integer, String])
      parent = event(input[:event_id].to_i)
      authorize(request, parent)
      rows = DB[:registrations].where(workshop_id: DB[:workshops].where(event_id: parent[:id]).select(:id)).order(:created_at, :id).all
      people = rows.map { |row| registration(row).merge(person: Auth.public_user(DB[:users][id: row[:user_id]])) }
      { attendees: people, report: attendance_report(rows) }
    end

    def self.attendance_report(rows)
      { confirmed: rows.count { |row| row[:status] == 'confirmed' }, waitlisted: rows.count { |row| row[:status] == 'waitlisted' },
        checked_in: rows.count { |row| row[:checked_in_at] } }
    end

    def self.checkin(request)
      input = request.input.permit(checked_in: [TrueClass, FalseClass])
      DB.transaction(mode: :immediate) do
        row = DB[:registrations][id: id(request)] or raise MK::NotFound
        w = DB[:workshops][id: row[:workshop_id]]
        authorize(request, event(w[:event_id]))
        raise MK::Conflict, 'Only confirmed guests can check in' unless row[:status] == 'confirmed'

        validate_checkin_time!(w)

        DB[:registrations].where(id: row[:id]).update(checked_in_at: input.fetch(:checked_in, true) ? Time.now.utc : nil)

        { registration: registration(DB[:registrations][id: row[:id]]) }
      end
    end

    def self.validate_checkin_time!(workshop)
      return if Time.now.utc >= workshop[:starts_at] - 86_400 && Time.now.utc <= workshop[:ends_at]

      raise MK::Conflict, 'Check-in opens 24 hours before the session and closes at its end'
    end
  end
end
