# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp14
  # Resource writes operations for booking.
  module Booking
    def self.resource_write(request, create: false)
      user = Auth.require_user!(request, 'admin')
      input = request.input.permit(name: String, description: String, kind: String, capacity: Integer, amenities: String,
                                   image_url: String, active: [TrueClass, FalseClass], version: Integer, opening_hours: Array)
      result = DB.transaction(mode: :immediate) do
        old = create ? {} : resource_record(id(request), include_inactive: true)
        raise MK::Conflict, 'Resource changed. Reload before saving.' if !create && input[:version] != old[:version]

        attrs = resource_attributes(old, input, user)
        hours = input[:opening_hours]
        validate_opening_hours!(hours, old) if hours
        attrs[:version] = create ? 1 : old[:version] + 1
        key = store_resource(old, attrs, create: create)
        replace_opening_hours(key, hours) if hours
        serialize_resource(DB[:resources][id: key])
      end
      { resource: result }
    end

    def self.resource_attributes(old, input, user)
      attrs = old.merge(input.to_h).slice(:name, :description, :kind, :capacity, :amenities, :image_url, :active)
      validate_resource!(attrs)
      image = attrs.fetch(:image_url, 'meeting')
      valid = %w[meeting podcast camera hero].include?(image) || DB[:uploads][id: image.delete_prefix('/uploads/'), user_id: user[:id]]
      raise MK::ValidationError, 'Choose a local photo or upload one' unless valid

      attrs.merge(image_url: image, updated_at: Time.now.utc)
    end

    def self.validate_resource!(attrs)
      valid = (2..100).cover?(attrs.fetch(:name, '').strip.length) && (10..5000).cover?(attrs.fetch(:description, '').strip.length)
      valid &&= KINDS.include?(attrs[:kind]) && (1..100).cover?(attrs[:capacity].to_i)
      raise MK::ValidationError, 'Enter a name, description, resource kind and capacity (1–100)' unless valid
      raise MK::ValidationError, 'Amenities must be at most 1000 characters' if attrs.fetch(:amenities, '').length > 1000
    end

    def self.store_resource(old, attrs, create:)
      return DB[:resources].insert(attrs.merge(active: attrs.fetch(:active, true), created_at: Time.now.utc)) if create

      DB[:resources].where(id: old[:id]).update(attrs)
      old[:id]
    end

    def self.replace_opening_hours(key, hours)
      DB[:opening_hours].where(resource_id: key).delete
      hours.each { |hour| DB[:opening_hours].insert(resource_id: key, weekday: hour['weekday'], opens: hour['opens'], closes: hour['closes']) }
    end
  end
end
