# frozen_string_literal: true

module SampleApp32
  class EffortRecord < Sequel::Model(DB[:effort_records])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:visit_id, :active_minutes, :observer_count, :distance_m, :covered_sites, :weather]
    end
  end
end
