# frozen_string_literal: true

module SampleApp23
  class Venue < Sequel::Model(DB[:venues])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:name, :surface]
    end
  end
end
