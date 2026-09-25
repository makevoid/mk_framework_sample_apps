# frozen_string_literal: true

module SampleApp30
  class TerritoryDraft < Sequel::Model(DB[:territory_drafts])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:cells]
    end
  end
end
