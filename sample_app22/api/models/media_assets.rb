# frozen_string_literal: true

module SampleApp22
  class MediaAsset < Sequel::Model(DB[:media_assets])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:name, :credit]
      validates_includes ['harbor-report', 'printing-room', 'night-garden'], :asset_key
    end
  end
end
