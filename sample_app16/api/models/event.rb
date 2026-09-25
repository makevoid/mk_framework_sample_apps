# frozen_string_literal: true

module SampleApp16
  # Sequel model and validation rules for event records.
  class Event < Sequel::Model(DB[:events])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_not_null [:title, :description, :venue, :image_url]
      validates_presence [:title, :description, :venue, :image_url]
    end

    def self.public_attributes_list
      [:id, :title, :description, :venue, :image_url, :created_at, :updated_at]
    end
  end
end
