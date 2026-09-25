# frozen_string_literal: true

module SampleApp29
  class Application < Sequel::Model(DB[:applications])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:notes]
    end
  end
end
