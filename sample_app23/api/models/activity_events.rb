# frozen_string_literal: true

module SampleApp23
  class ActivityEvent < Sequel::Model(DB[:activity_events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
    end
  end
end
