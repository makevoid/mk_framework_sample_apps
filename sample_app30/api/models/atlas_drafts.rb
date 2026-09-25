# frozen_string_literal: true

module SampleApp30
  class AtlasDraft < Sequel::Model(DB[:atlas_drafts])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title]
    end
  end
end
