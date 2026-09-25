# frozen_string_literal: true

module SampleApp17
  # Sequel model and validation rules for group records.
  class Group < Sequel::Model(DB[:groups])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_not_null [:name, :description, :currency]
      validates_presence [:name, :description, :currency]
    end

    def self.public_attributes_list
      [:id, :name, :description, :currency, :created_at, :updated_at]
    end
  end
end
