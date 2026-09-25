# frozen_string_literal: true

module SampleApp8
  # Sequel model and validation rules for product records.
  class Product < Sequel::Model(DB[:products])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_max_length 140, :name
      validates_max_length 10_000, :description
      validates_max_length 500, :image_url
      validates_max_length 80, :category
      errors.add(:price_cents, 'must be between 0 and 100000000') unless price_cents.is_a?(Integer) && (0..100_000_000).cover?(price_cents)
      errors.add(:stock, 'must be between 0 and 1000000') unless stock.is_a?(Integer) && (0..1_000_000).cover?(stock)
      validates_not_null [:name, :description, :price_cents, :image_url, :category, :stock]
      validates_presence [:name, :description, :image_url, :category]
    end

    def self.public_attributes_list
      [:id, :name, :description, :price_cents, :image_url, :category, :stock, :created_at, :updated_at]
    end
  end
end
