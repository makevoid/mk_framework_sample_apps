# frozen_string_literal: true

module SampleApp25
  class Participation < Sequel::Model(DB[:participations])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:role, :notes]
    end
  end
end
