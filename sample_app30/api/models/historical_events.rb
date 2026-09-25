# frozen_string_literal: true

module SampleApp30
  class HistoricalEvent < Sequel::Model(DB[:historical_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :description, :cells]
    end
  end
end
