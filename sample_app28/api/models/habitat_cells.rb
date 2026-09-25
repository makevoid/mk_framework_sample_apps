# frozen_string_literal: true

module SampleApp28
  class HabitatCell < Sequel::Model(DB[:habitat_cells])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:habitat, :populations]
    end
  end
end
