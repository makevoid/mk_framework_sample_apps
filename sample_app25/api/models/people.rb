# frozen_string_literal: true

module SampleApp25
  class Person < Sequel::Model(DB[:people])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:display_name, :biography, :portrait]
    end
  end
end
