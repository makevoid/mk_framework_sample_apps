# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Workshop writes operations for assembly.
  module Assembly
    def self.write_workshop(request, create: false)
      input = request.input.permit(event_id: Integer, title: String, agenda: String, starts_at: String, ends_at: String, capacity: Integer,
                                   speaker_id: [Integer, NilClass], version: Integer)
      DB.transaction(mode: :immediate) do
        old = create ? {} : (DB[:workshops][id: id(request)] || (raise MK::NotFound))
        parent = event(create ? input[:event_id] : old[:event_id])
        authorize(request, parent)
        validate_workshop_edit!(old, input, parent)
        attrs = workshop_attributes(old, input, parent)
        validate_registration_changes!(old, attrs) unless create
        key = store_workshop(old, attrs)
        promote(key)
        { workshop: workshop(DB[:workshops][id: key]) }
      end
    end

    def self.validate_workshop_edit!(old, input, parent)
      raise MK::Conflict, 'Cancelled events cannot change' if parent[:status] == 'cancelled'
      raise MK::Conflict, 'Session changed. Reload before saving.' if !old.empty? && input[:version] != old[:version]
    end

    def self.workshop_attributes(old, input, parent)
      values = old.merge(input.to_h)
      first, last = workshop_times(old, input)
      capacity = values[:capacity]
      raise MK::ValidationError, 'Capacity must be 1–1000' unless capacity.is_a?(Integer) && (1..1000).cover?(capacity)

      speaker = values[:speaker_id]
      raise MK::ValidationError, 'Choose a speaker from this event' if speaker && !DB[:speakers][id: speaker, event_id: parent[:id]]

      { event_id: parent[:id], title: text(values[:title], 2, 140), agenda: text(values[:agenda], 2, 4000), starts_at: first, ends_at: last,
        capacity: capacity, speaker_id: speaker, version: old.empty? ? 1 : old[:version] + 1 }
    end

    def self.workshop_times(old, input)
      first = input.key?(:starts_at) ? timestamp(input[:starts_at]) : old[:starts_at]
      last = input.key?(:ends_at) ? timestamp(input[:ends_at]) : old[:ends_at]
      raise MK::ValidationError, 'Choose future start and end times, at most 24 hours apart' unless valid_workshop_times?(first, last)

      [first, last]
    end

    def self.valid_workshop_times?(first, last)
      first && last && first > Time.now.utc && last > first && last - first <= 86_400
    end

    def self.validate_registration_changes!(old, attrs)
      registrations = DB[:registrations].where(workshop_id: old[:id])
      raise MK::Conflict, 'Capacity cannot fall below confirmed attendance' if attrs[:capacity] < registrations.where(status: 'confirmed').count
      return if attrs.values_at(:starts_at, :ends_at) == old.values_at(:starts_at, :ends_at) || registrations.exclude(status: 'cancelled').empty?

      raise MK::Conflict, 'Cancel registrations before changing session times'
    end

    def self.store_workshop(old, attrs)
      return DB[:workshops].insert(attrs) if old.empty?

      DB[:workshops].where(id: old[:id]).update(attrs)
      old[:id]
    end

    def self.delete_workshop(request)
      DB.transaction(mode: :immediate) do
        row = DB[:workshops][id: id(request)] or raise MK::NotFound
        parent = event(row[:event_id])
        authorize(request, parent)
        raise MK::Conflict, 'A session with registration history cannot be deleted' unless DB[:registrations].where(workshop_id: row[:id]).empty?
        raise MK::Conflict, 'Unpublish the event before removing sessions' if parent[:status] == 'published'

        DB[:workshops].where(id: row[:id]).delete
        { deleted: true }
      end
    end
  end
end
