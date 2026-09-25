# frozen_string_literal: true

module SampleApp13
  # Sequel model and validation rules for place records.
  class Place < Sequel::Model(DB[:places])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_not_null [:name, :description, :category, :latitude, :longitude, :opening_notes, :accessibility]
      validates_presence [:name, :description, :category, :opening_notes, :accessibility]
    end

    def self.public_attributes_list
      [:id, :name, :description, :category, :latitude, :longitude, :opening_notes, :accessibility, :created_at, :updated_at]
    end
  end
end
