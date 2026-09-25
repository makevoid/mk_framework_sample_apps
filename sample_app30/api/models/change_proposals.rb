# frozen_string_literal: true

module SampleApp30
  class ChangeProposal < Sequel::Model(DB[:change_proposals])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :description, :kind, :value, :event_title]
    end
  end
end
