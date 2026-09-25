# frozen_string_literal: true

module SampleApp32
  class ReviewDecision < Sequel::Model(DB[:review_decisions])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:encounter_id, :outcome, :reviewer, :rationale, :evidence_fingerprint]
    end
  end
end
