# frozen_string_literal: true

module SampleApp27
  class BallotDraft < Sequel::Model(DB[:ballot_drafts])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:choices]
    end
  end
end
