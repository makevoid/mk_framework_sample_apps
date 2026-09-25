# frozen_string_literal: true

module SampleApp12
  # Sequel model and validation rules for listing records.
  class Listing < Sequel::Model(DB[:listings])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_not_null [:title, :description, :category, :brand, :price_cents, :condition, :town, :neighborhood, :pickup, :status]
      validates_presence [:title, :description, :category, :brand, :condition, :town, :neighborhood, :pickup, :status]
    end

    def self.public_attributes_list
      [:id, :title, :description, :category, :brand, :price_cents, :condition, :town, :neighborhood, :pickup, :status, :created_at, :updated_at]
    end
  end
end
