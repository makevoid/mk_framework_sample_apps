# frozen_string_literal: true

module SampleApp24
  class Find < Sequel::Model(DB[:finds])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:name, :material, :description, :asset_key]
    end
  end
end
