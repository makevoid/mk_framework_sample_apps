# frozen_string_literal: true

module SampleApp23
  class Dispute < Sequel::Model(DB[:disputes])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:reason]
    end
  end
end
