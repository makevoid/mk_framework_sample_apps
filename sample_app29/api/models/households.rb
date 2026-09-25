# frozen_string_literal: true

module SampleApp29
  class Household < Sequel::Model(DB[:households])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :description, :color]
    end
  end
end
