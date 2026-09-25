# frozen_string_literal: true

module SampleApp32
  class SummarySnapshot < Sequel::Model(DB[:summary_snapshots])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:project_id, :protocol_id, :year, :season, :title, :manifest, :fingerprint]
    end
  end
end
