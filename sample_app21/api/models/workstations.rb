# frozen_string_literal: true

module SampleApp21
  class Workstation < Sequel::Model(DB[:workstations])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :status]
    end

    def self.public_attributes_list
      [:id, :name, :description, :status, :version, :created_at, :updated_at]
    end
  end
end
