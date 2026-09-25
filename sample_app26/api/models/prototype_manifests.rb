# frozen_string_literal: true

module SampleApp26
  class PrototypeManifest < Sequel::Model(DB[:prototype_manifests])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :manifest]
    end
  end
end
