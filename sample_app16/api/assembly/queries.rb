# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Queries operations for assembly.
  module Assembly
    def self.workshop(row)
      registrations = DB[:registrations].where(workshop_id: row[:id])
      confirmed = registrations.where(status: 'confirmed').count
      row.merge(confirmed: confirmed, available: [row[:capacity] - confirmed, 0].max, waitlisted: registrations.where(status: 'waitlisted').count,
                speaker: row[:speaker_id] && DB[:speakers][id: row[:speaker_id]])
    end

    def self.serialize(row)
      sessions = DB[:workshops].where(event_id: row[:id]).order(:starts_at, :id).all.map { |session| workshop(session) }
      available = sessions.sum { |session| session[:starts_at] > Time.now.utc ? session[:available] : 0 }
      row.reject { |key, _| key == :tags_json }.merge(
        tags: JSON.parse(row[:tags_json]), organizer: DB[:users][id: row[:user_id]][:name], workshops: sessions,
        speakers: DB[:speakers].where(event_id: row[:id]).order(:id).all, starts_at: sessions.first&.fetch(:starts_at), available: available
      )
    end

    def self.events(request)
      input = request.input.permit(q: String, tag: String, date: String)
      ds = event_scope(input)
      page = request.page
      # Chronological ordering remains stable across pagination.
      ds = ds.order(Sequel.lit('(SELECT MIN(starts_at) FROM workshops WHERE workshops.event_id = events.id)'), :id)
      { events: ds.limit(page[:limit], page[:offset]).all.map { |row| serialize(row) }, total: ds.count }
    end

    def self.event_scope(input)
      ds = DB[:events].where(status: 'published', id: DB[:workshops].where { ends_at > Time.now.utc }.select(:event_id))
      q = input.fetch(:q, '').strip[0, 100]
      ds = ds.where(Sequel.ilike(:title, "%#{ds.escape_like(q)}%")) unless q.empty?
      tag = input[:tag]
      ds = ds.where(Sequel.like(:tags_json, "%\"#{tag}\"%")) if TAGS.include?(tag)
      return ds if input.fetch(:date, '').empty?

      from = event_day(input[:date])
      ds.where(id: DB[:workshops].where(starts_at: from...(from + 86_400)).select(:event_id))
    end

    def self.event_day(value)
      day = Date.iso8601(value)
      Time.utc(day.year, day.month, day.day)
    rescue ArgumentError
      raise MK::BadRequest, 'Choose a valid date'
    end

    def self.show(request) = { event: serialize(public_event(id(request))) }

    def self.managed(request)
      user = Auth.require_user!(request, 'organizer', 'admin')
      ds = DB[:events]
      ds = ds.where(user_id: user[:id]) unless user[:role] == 'admin'
      page = request.page
      { events: ds.order(Sequel.desc(:id)).limit(page[:limit], page[:offset]).all.map { |row| serialize(row) }, total: ds.count }
    end

    def self.manage_show(request)
      row = event(id(request))
      authorize(request, row)
      { event: serialize(row) }
    end
  end
end
