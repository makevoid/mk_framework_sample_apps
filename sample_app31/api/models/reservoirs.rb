# frozen_string_literal: true

module SampleApp31
  class Reservoir < Sequel::Model(DB[:reservoirs])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:node_id, :capacity, :initial_units]
    end
  end
end
