# frozen_string_literal: true

require 'json'
module SampleApp12
  # Manages marketplace listings, ownership, and buyer interactions.
  module Market
    LISTING_FIELDS = { title: String, description: String, category: String, brand: String, price_cents: Integer, condition: String, town: String,
                       neighborhood: String, pickup: String, status: String, specs: Hash, photos: Array, review_note: String }.freeze
    TRANSITIONS = { 'draft' => %w[draft pending], 'pending' => %w[pending draft], 'published' => %w[published pending draft reserved sold],
                    'reserved' => %w[reserved pending published sold draft], 'sold' => %w[sold draft pending],
                    'rejected' => %w[rejected draft pending], 'hidden' => %w[hidden draft] }.freeze
    CATEGORIES = { 'phones' => %w[storage battery_health], 'tablets' => %w[storage battery_health], 'laptops' => %w[cpu ram storage], 'graphics-cards' => %w[chipset memory],
                   'pc-builds' => %w[cpu gpu ram storage], 'monitors' => %w[size resolution], 'consoles' => %w[storage], 'accessories' => %w[compatibility] }.freeze
    TOWNS = %w[Zurich Winterthur Baden Uster Zug].freeze
    CONDITIONS = ['Like new', 'Good', 'Fair'].freeze
    LIVE = %w[published reserved sold].freeze
    FILTERS = { q: String, category: String, brand: String, condition: String, town: String, min_price: [String, Integer], max_price: [String, Integer], status: String }.freeze
    def self.owned(user) = user[:role] == 'admin' ? Listing.dataset : Listing.where(owner_id: user[:id])
    def self.public_scope = Listing.where(status: LIVE)

    def self.text!(value, min, max, label)
      raise MK::ValidationError, "#{label} must contain #{min}–#{max} characters" unless value.is_a?(String) && (min..max).cover?(value.strip.length)

      value.strip
    end

    def self.photo_urls!(values, user, existing = [])
      raise MK::ValidationError, 'Add one to six local photographs' unless values.is_a?(Array) && (1..6).cover?(values.size) && values.uniq.size == values.size

      values.each do |url|
        next if existing.include?(url) || owned_photo?(url, user)

        raise MK::ValidationError, 'Upload your own local photographs'
      end
      values
    end

    def self.owned_photo?(url, user)
      url.is_a?(String) && %r{\A/uploads/[a-f0-9]{32}\z}.match?(url) && DB[:uploads][id: url.split('/').last, user_id: user[:id]]
    end
  end
end

require_relative 'market/queries'
require_relative 'market/filters'
require_relative 'market/listing_writes'
require_relative 'market/saved_searches'
require_relative 'market/inquiries'
require_relative 'market/reports'
