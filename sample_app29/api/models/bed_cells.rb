# frozen_string_literal: true

module SampleApp29
  class BedCell < Sequel::Model(DB[:bed_cells])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:kind]
    end
  end
end
