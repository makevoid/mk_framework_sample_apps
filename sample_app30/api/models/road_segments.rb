# frozen_string_literal: true

module SampleApp30
  class RoadSegment < Sequel::Model(DB[:road_segments])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name]
    end
  end
end
