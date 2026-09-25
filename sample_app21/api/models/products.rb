# frozen_string_literal: true

module SampleApp21
  class Product < Sequel::Model(DB[:products])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :sku]
    end

    def self.public_attributes_list
      [:id, :name, :sku, :description, :version, :created_at, :updated_at]
    end
  end
end
