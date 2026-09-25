# frozen_string_literal: true

module SampleApp25
  class ClaimEvidence < Sequel::Model(DB[:claim_evidence])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:stance, :notes]
    end
  end
end
