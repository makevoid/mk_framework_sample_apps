# frozen_string_literal: true

module SampleApp24
  class ArchiveSnapshot < Sequel::Model(DB[:archive_snapshots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:manifest]
    end
  end
end
