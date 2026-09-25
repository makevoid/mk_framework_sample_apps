# frozen_string_literal: true

module SampleApp28
  class PopulationEvent < Sequel::Model(DB[:population_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:phase, :explanation]
    end
  end
end
