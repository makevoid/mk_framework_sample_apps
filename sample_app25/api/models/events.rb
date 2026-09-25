# frozen_string_literal: true

module SampleApp25
  class Event < Sequel::Model(DB[:events])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:title, :kind, :place, :notes]
    end
  end
end
