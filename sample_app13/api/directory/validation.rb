# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp13
  # Validation operations for directory.
  module Directory
    def self.payload!(input, user, existing = [])
      payload = input.slice(*FIELDS.keys)
      lengths = { name: [3, 120], description: [20, 10_000], opening_notes: [3, 2000], accessibility: [3, 2000] }
      lengths.each { |key, bounds| payload[key] = text!(payload[key], *bounds, key.to_s) }
      validate_place!(payload)
      payload[:amenities] = validated_amenities(payload[:amenities])
      validate_photos!(payload[:photos], user, existing)
      payload
    end

    def self.validate_place!(payload)
      raise MK::ValidationError, 'Choose a place category' unless CATEGORIES.include?(payload[:category])
      return if valid_coordinate?(payload[:latitude], -85..85) && valid_coordinate?(payload[:longitude], -180..180)

      raise MK::ValidationError, 'Drop a valid pin or enter coordinates'
    end

    def self.validated_amenities(amenities)
      raise MK::ValidationError, 'Choose known amenities' unless amenities.is_a?(Array) && amenities.size <= AMENITIES.size && (amenities - AMENITIES).empty?

      amenities.uniq
    end

    def self.validate_photos!(photos, user, existing)
      raise MK::ValidationError, 'Upload one to six local photographs' unless photos.is_a?(Array) && (1..6).cover?(photos.size) && photos.uniq.size == photos.size

      photos.each do |url|
        next if existing.include?(url)
        raise MK::ValidationError, 'Upload your own photographs' unless owned_photo?(url, user)
      end
    end

    def self.owned_photo?(url, user)
      url.is_a?(String) && %r{\A/uploads/[a-f0-9]{32}\z}.match?(url) && DB[:uploads][id: url.split('/').last, user_id: user[:id]]
    end
  end
end
