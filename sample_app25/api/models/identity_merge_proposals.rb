# frozen_string_literal: true

module SampleApp25
  class IdentityMergeProposal < Sequel::Model(DB[:identity_merge_proposals])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:reason, :status]
    end
  end
end
