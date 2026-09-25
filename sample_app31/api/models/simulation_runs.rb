# frozen_string_literal: true

module SampleApp31
  class SimulationRun < Sequel::Model(DB[:simulation_runs])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:network_id, :revision_id, :title, :manifest, :fingerprint, :turn, :status]
    end
  end
end
