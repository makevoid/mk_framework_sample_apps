# frozen_string_literal: true

module SampleApp31
  class ScenarioRevision < Sequel::Model(DB[:scenario_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:network_id, :title]
    end
  end
end
