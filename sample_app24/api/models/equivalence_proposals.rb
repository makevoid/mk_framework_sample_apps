# frozen_string_literal: true

module SampleApp24
  class EquivalenceProposal < Sequel::Model(DB[:equivalence_proposals])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:reason, :status]
    end
  end
end
