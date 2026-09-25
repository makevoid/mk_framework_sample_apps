# frozen_string_literal: true

module SampleApp32
  class DuplicateMember < Sequel::Model(DB[:duplicate_members])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:group_id, :encounter_id]
    end
  end
end
