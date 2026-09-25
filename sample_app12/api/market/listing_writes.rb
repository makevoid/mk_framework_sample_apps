# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp12
  # Listing writes operations for market.
  module Market
    def self.save(request, id = nil)
      user = Auth.require_user!(request)
      input = request.input.permit(**LISTING_FIELDS)
      DB.transaction(mode: :immediate) { save_listing(user, input, id) }
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new('Check the listing', details: err.model.errors)
    end

    def self.save_listing(user, input, record_id)
      item = record_id ? (owned(user)[id: record_id] or raise MK::NotFound) : Listing.new(owner_id: user[:id], status: 'draft', specs_json: '{}', review_note: '')
      target = next_status!(item, input, user)
      photos = listing_photos(item, input, user)
      specs = input.delete(:specs) || JSON.parse(item.specs_json)
      item.set(input.merge(status: target))
      validate_listing!(item, specs)
      item.save
      DB[:photos].where(listing_id: item.id).delete
      photos.each_with_index { |url, index| DB[:photos].insert(listing_id: item.id, url: url, position: index) }
      { listing: listing_hash(item, user, private: true) }
    end

    def self.next_status!(item, input, user)
      before = item.status
      target = input.fetch(:status, before)
      allowed = user[:role] == 'admin' ? TRANSITIONS.keys : TRANSITIONS.fetch(before)
      raise MK::Conflict, 'This listing cannot make that status transition' unless allowed.include?(target)
      return target if user[:role] == 'admin'

      input.delete(:review_note)
      # Public content edits need review; status-only reservations remain immediate.
      target = 'pending' if LIVE.include?(before) && (input.keys - [:status]).any? && !%w[draft sold].include?(target)
      target
    end

    def self.listing_photos(item, input, user)
      existing = item.id ? DB[:photos].where(listing_id: item.id).select_map(:url) : []
      photo_urls!(input.delete(:photos) || existing, user, existing)
    end

    def self.validate_listing!(item, specs)
      fields = CATEGORIES[item.category] or raise MK::ValidationError, 'Choose an electronics category'
      validate_listing_choices!(item)
      { title: [3, 120], description: [20, 10_000], brand: [1, 60], neighborhood: [1, 100], review_note: [0, 2000] }.each do |key, bounds|
        item[key] = text!(item[key], *bounds, key.to_s)
      end
      validate_specs!(specs, fields)
      item.specs_json = JSON.generate(specs)
    end

    def self.validate_listing_choices!(item)
      raise MK::ValidationError, 'Choose a local town and condition' unless TOWNS.include?(item.town) && CONDITIONS.include?(item.condition)
      raise MK::ValidationError, 'Choose a pickup preference' unless ['Flexible', 'Evenings', 'Weekends'].include?(item.pickup)
      raise MK::ValidationError, 'Price must be between 0 and 100000 CHF' unless item.price_cents.is_a?(Integer) && (0..10_000_000).cover?(item.price_cents)
    end

    def self.validate_specs!(specs, fields)
      unless specs.is_a?(Hash) && specs.keys.sort == fields.sort && specs.values.all? { |value| value.is_a?(String) && (1..100).cover?(value.strip.length) }
        raise MK::ValidationError, 'Use the specifications for this category'
      end

      validate_battery_health!(specs['battery_health'])
    end

    def self.validate_battery_health!(health)
      return unless health
      return if /\A\d{1,3}\z/.match?(health) && (1..100).cover?(health.to_i)

      raise MK::ValidationError, 'Battery health must be 1–100 percent'
    end
  end
end
