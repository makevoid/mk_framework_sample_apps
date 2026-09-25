# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Registration operations for assembly.
  module Assembly
    def self.promote(key)
      row = DB[:workshops][id: key]
      return if row[:starts_at] <= Time.now.utc || event(row[:event_id])[:status] == 'cancelled'

      ds = DB[:registrations].where(workshop_id: key)
      space = row[:capacity] - ds.where(status: 'confirmed').count
      return unless space.positive?

      ds.where(status: 'waitlisted').order(:created_at, :id).limit([space, 0].max).select_map(:id).each do |id|
        DB[:registrations].where(id: id).update(status: 'confirmed')
      end
    end

    def self.registration(row)
      w = DB[:workshops][id: row[:workshop_id]]
      parent = event(w[:event_id])
      queue = DB[:registrations].where(workshop_id: w[:id], status: 'waitlisted').order(:created_at, :id).select_map(:id)
      row.merge(title: w[:title], event_title: parent[:title], event_id: parent[:id], venue: parent[:venue], starts_at: w[:starts_at], ends_at: w[:ends_at],
                position: row[:status] == 'waitlisted' ? queue.index(row[:id]).to_i + 1 : nil)
    end

    def self.register(request)
      user = Auth.require_user!(request)
      input = request.input.permit(workshop_id: Integer)
      key = request.path_params[:workshop_id] ? Integer(request.path_params[:workshop_id]) : input[:workshop_id]
      DB.transaction(mode: :immediate) do
        row = DB[:workshops][id: key] or raise MK::NotFound
        public_event(row[:event_id])
        raise MK::Conflict, 'Registration is closed for this session' if row[:starts_at] <= Time.now.utc

        registration_id = register_participant(row, user)
        { registration: registration(DB[:registrations][id: registration_id]) }
      end
    end

    def self.register_participant(row, user)
      dataset = DB[:registrations].where(workshop_id: row[:id])
      old = dataset[user_id: user[:id]]
      raise MK::Conflict, 'You already registered for this session' if old && old[:status] != 'cancelled'

      promote(row[:id])
      values = { status: dataset.where(status: 'confirmed').count < row[:capacity] ? 'confirmed' : 'waitlisted', created_at: Time.now.utc, checked_in_at: nil }
      return dataset.insert(values.merge(workshop_id: row[:id], user_id: user[:id])) unless old

      dataset.where(id: old[:id]).update(values)
      old[:id]
    end

    def self.registrations(request)
      user = Auth.require_user!(request)
      { registrations: DB[:registrations].where(user_id: user[:id]).order(Sequel.desc(:created_at), Sequel.desc(:id)).all.map do |x|
        registration(x)
      end }
    end

    def self.cancel(request)
      user = Auth.require_user!(request)
      DB.transaction(mode: :immediate) do
        row = DB[:registrations][id: id(request), user_id: user[:id]] or raise MK::NotFound
        w = DB[:workshops][id: row[:workshop_id]]
        raise MK::Conflict, 'Past or checked-in registrations cannot be cancelled' if w[:starts_at] <= Time.now.utc || row[:checked_in_at]

        DB[:registrations].where(id: row[:id]).update(status: 'cancelled')
        promote(row[:workshop_id])
        { cancelled: true }
      end
    end
  end
end
