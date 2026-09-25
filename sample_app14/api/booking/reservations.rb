# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp14
  # Reservations operations for booking.
  module Booking
    def self.book(request)
      user = Auth.require_user!(request)
      input = request.input.permit(resource_id: Integer, date: String, start_time: String, end_time: String, purpose: String)
      resource_id = request.path_params[:resource_id] ? Integer(request.path_params[:resource_id]) : input[:resource_id]
      day, times, first, last = interval(input)
      purpose = input.fetch(:purpose, '').strip
      raise MK::ValidationError, 'Enter a purpose of 2–200 characters' unless (2..200).cover?(purpose.length)

      row = DB.transaction(mode: :immediate) do
        check_open!(resource_id, day, times)

        check_free!(resource_id, first, last)
        key = DB[:bookings].insert(resource_id: resource_id, user_id: user[:id], starts_at: first, ends_at: last, purpose: purpose, status: 'confirmed', created_at: Time.now.utc)
        DB[:bookings][id: key]
      end
      { booking: row }
    end

    def self.check_open!(resource_id, day, times)
      resource_record(resource_id)
      hours = DB[:opening_hours][resource_id: resource_id, weekday: day.wday]
      return if hours && times[0] >= hours[:opens] && times[1] <= hours[:closes]

      raise MK::ValidationError, 'Choose an interval inside opening hours'
    end

    def self.bookings(request)
      user = Auth.require_user!(request)
      input = request.input.permit(status: String, date: String, limit: [Integer, String], offset: [Integer, String])
      dataset = booking_scope(user, input)
      page = request.page
      rows = dataset.order(Sequel.desc(:starts_at)).limit(page[:limit], page[:offset]).all.map { |row| booking_hash(row, user) }
      { bookings: rows, total: dataset.count }
    end

    def self.booking_scope(user, input)
      dataset = DB[:bookings]
      dataset = dataset.where(user_id: user[:id]) unless user[:role] == 'admin'
      dataset = dataset.where(status: input[:status]) if %w[confirmed cancelled].include?(input[:status])
      return dataset if input.fetch(:date, '').empty?

      day = date(input[:date])
      overlaps(dataset, local_time(day, 0), local_time(day + 1, 0))
    end

    def self.booking_hash(row, user)
      value = row.merge(resource_name: DB[:resources][id: row[:resource_id]][:name])
      value[:member_name] = DB[:users][id: row[:user_id]][:name] if user[:role] == 'admin'
      value
    end

    def self.cancel(request)
      user = Auth.require_user!(request)
      row = DB.transaction(mode: :immediate) do
        ds = DB[:bookings].where(id: id(request))
        ds = ds.where(user_id: user[:id]) unless user[:role] == 'admin'
        row = ds.first or raise MK::NotFound
        raise MK::Conflict, 'Only upcoming confirmed bookings can be cancelled' unless row[:status] == 'confirmed' && row[:starts_at] > Time.now.utc

        ds.update(status: 'cancelled', cancelled_at: Time.now.utc)
        ds.first
      end
      { booking: row }
    end
  end
end
