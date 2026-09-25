# frozen_string_literal: true

module SampleApp28
  class Species < Sequel::Model(DB[:species])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :description, :kind, :habitats, :asset_key]
    end
  end
end
