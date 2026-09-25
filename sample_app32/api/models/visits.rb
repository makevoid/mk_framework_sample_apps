# frozen_string_literal: true

module SampleApp32
  class Visit < Sequel::Model(DB[:visits])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:project_id, :kind, :title, :date, :season, :start_minute, :end_minute, :location_manifest]
    end
  end
end
