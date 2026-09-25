# frozen_string_literal: true

module SampleApp29
  class Season < Sequel::Model(DB[:seasons])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name]
    end
  end
end
