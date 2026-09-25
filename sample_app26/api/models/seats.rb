# frozen_string_literal: true

module SampleApp26
  class Seat < Sequel::Model(DB[:seats])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name]
    end
  end
end
