# frozen_string_literal: true

module SampleApp30
  class EraSnapshot < Sequel::Model(DB[:era_snapshots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :manifest, :fingerprint]
    end
  end
end
