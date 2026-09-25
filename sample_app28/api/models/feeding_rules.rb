# frozen_string_literal: true

module SampleApp28
  class FeedingRule < Sequel::Model(DB[:feeding_rules])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence []
    end
  end
end
