# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Speakers operations for assembly.
  module Assembly
    def self.replace_speakers(key, people)
      raise MK::ValidationError, 'Use up to 20 speakers' unless people.size <= 20

      # Replace speaker profiles only when no session references them.
      existing = DB[:speakers].where(event_id: key).select_map(:id)
      keep = people.filter_map { |person| person.is_a?(Hash) ? person['id'] : nil }
      removed = existing - keep
      raise MK::Conflict, 'Remove speaker from sessions first' unless DB[:workshops].where(speaker_id: removed).empty?

      DB[:speakers].where(id: removed).delete
      people.each { |person| store_speaker(key, person, existing) }
    end

    def self.store_speaker(key, person, existing)
      raise MK::ValidationError, 'Invalid speaker' unless person.is_a?(Hash)

      values = { name: text(person['name'], 2, 100), bio: text(person['bio'], 2, 2000) }
      if person['id']
        raise MK::ValidationError, 'Speaker belongs to another event' unless existing.include?(person['id'])

        DB[:speakers].where(id: person['id']).update(values)
      else
        DB[:speakers].insert(values.merge(event_id: key))
      end
    end
  end
end
