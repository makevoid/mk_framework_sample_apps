# frozen_string_literal: true

module SampleApp30
  class TerrainRevision < Sequel::Model(DB[:terrain_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:terrain]
    end
  end
end
