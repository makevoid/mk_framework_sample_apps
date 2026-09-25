# frozen_string_literal: true

module SampleApp33
  class SimulationRun < Sequel::Model(DB[:simulation_runs])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:neighborhood_id, :revision_id, :title, :manifest, :fingerprint, :interval, :status]
    end
  end
end
