# frozen_string_literal: true

module SampleApp29
  class CropFamily < Sequel::Model(DB[:crop_families])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :asset_key, :notes]
    end
  end
end
