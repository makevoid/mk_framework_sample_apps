# frozen_string_literal: true

module SampleApp15
  # Sequel model and validation rules for recipe records.
  class Recipe < Sequel::Model(DB[:recipes])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_not_null [:title, :description, :servings, :prep_minutes, :image_url]
      validates_presence [:title, :description, :image_url]
    end

    def self.public_attributes_list
      [:id, :title, :description, :servings, :prep_minutes, :image_url, :created_at, :updated_at]
    end
  end
end
