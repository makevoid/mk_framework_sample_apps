# frozen_string_literal: true

module SampleApp31
  class DemandProfile < Sequel::Model(DB[:demand_profiles])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:node_id, :units]
    end
  end
end
