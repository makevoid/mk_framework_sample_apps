# frozen_string_literal: true

module SampleApp33
  class ScenarioRevision < Sequel::Model(DB[:scenario_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:neighborhood_id, :title]
    end
  end
end
