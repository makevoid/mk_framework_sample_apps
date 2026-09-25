# frozen_string_literal: true

module SampleApp32
  class DuplicateGroup < Sequel::Model(DB[:duplicate_groups])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:visit_id, :canonical_encounter_id, :reason, :status]
    end
  end
end
