# frozen_string_literal: true

module SampleApp14
  # Sequel model and validation rules for resource records.
  class Resource < Sequel::Model(DB[:resources])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_not_null [:name, :description, :kind, :capacity, :amenities, :image_url]
      validates_presence [:name, :description, :kind, :amenities, :image_url]
    end

    def self.public_attributes_list
      [:id, :name, :description, :kind, :capacity, :amenities, :image_url, :created_at, :updated_at]
    end
  end
end
