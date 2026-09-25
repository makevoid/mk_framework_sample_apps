# frozen_string_literal: true

module SampleApp32
  class IdentificationProposal < Sequel::Model(DB[:identification_proposals])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:encounter_id, :taxon_id, :confidence, :rationale]
    end
  end
end
