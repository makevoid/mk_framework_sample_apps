# frozen_string_literal: true

module SampleApp26
  class Scenario < Sequel::Model(DB[:scenarios])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :description, :requirements]
    end
  end
end
