# frozen_string_literal: true

module SampleApp26
  class ComponentRevision < Sequel::Model(DB[:component_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :text, :asset_key]
    end
  end
end
