# frozen_string_literal: true

module SampleApp22
  class Pitch < Sequel::Model(DB[:pitches])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:title, :angle, :reporter]
    end
  end
end
