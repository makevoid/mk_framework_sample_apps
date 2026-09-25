# frozen_string_literal: true

module SampleApp26
  class Session < Sequel::Model(DB[:sessions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :setup]
    end
  end
end
