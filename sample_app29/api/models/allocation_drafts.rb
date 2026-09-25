# frozen_string_literal: true

module SampleApp29
  class AllocationDraft < Sequel::Model(DB[:allocation_drafts])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :explanation]
    end
  end
end
