# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Event writes operations for assembly.
  module Assembly
    def self.write_event(request, create: false)
      user = Auth.require_user!(request, 'organizer', 'admin')
      input = request.input.permit(title: String, description: String, venue: String, image_url: String, status: String, tags: Array, speakers: Array, version: Integer)
      DB.transaction(mode: :immediate) do
        old = create ? {} : event(id(request))
        authorize(request, old) unless create
        raise MK::Conflict, 'Event changed. Reload before saving.' if !create && old[:version] != input[:version]

        attrs = event_attributes(old, input, user)
        key = store_event(old, attrs, user)
        replace_speakers(key, input[:speakers]) if input.key?(:speakers)
        cancel_event_registrations(key) if attrs[:status] == 'cancelled'
        { event: serialize(event(key)) }
      end
    end

    def self.event_attributes(old, input, user)
      values = old.merge(input.to_h)
      attrs = event_text_attributes(values)
      validate_event_status!(old, attrs[:status])
      tags = input.fetch(:tags, old.empty? ? [] : JSON.parse(old[:tags_json]))
      raise MK::ValidationError, 'Choose known topics' unless tags.size <= 4 && tags.all? { |tag| TAGS.include?(tag) }

      validate_event_image!(attrs[:image_url], old, user)
      validate_publishing!(old) if attrs[:status] == 'published'
      attrs.merge(tags_json: JSON.generate(tags), version: old.empty? ? 1 : old[:version] + 1)
    end

    def self.validate_event_status!(old, status)
      raise MK::ValidationError, 'Choose draft, published or cancelled' unless %w[draft published cancelled].include?(status)
      raise MK::Conflict, 'A cancelled event cannot reopen' if old[:status] == 'cancelled' && status != 'cancelled'
    end

    def self.validate_event_image!(image, old, user)
      return if %w[hero code repair games].include?(image) || image == old[:image_url] || DB[:uploads][id: image.delete_prefix('/uploads/'), user_id: user[:id]]

      raise MK::ValidationError, 'Choose a local poster or upload one'
    end

    def self.validate_publishing!(old)
      return unless old.empty? || DB[:workshops].where(event_id: old[:id]).where { starts_at > Time.now.utc }.empty?

      raise MK::Conflict, 'Add an upcoming session before publishing'
    end

    def self.store_event(old, attrs, user)
      return DB[:events].insert(attrs.merge(user_id: user[:id], created_at: Time.now.utc)) if old.empty?

      DB[:events].where(id: old[:id]).update(attrs)
      old[:id]
    end

    def self.cancel_event_registrations(key)
      workshops = DB[:workshops].where(event_id: key).select(:id)
      DB[:registrations].where(workshop_id: workshops).exclude(status: 'cancelled').update(status: 'cancelled', checked_in_at: nil)
    end

    def self.event_text_attributes(values)
      { title: text(values[:title], 2, 140), description: text(values[:description], 10, 6000), venue: text(values[:venue], 2, 200),
        image_url: values.fetch(:image_url, 'code'), status: values.fetch(:status, 'draft'), updated_at: Time.now.utc }
    end
  end
end
