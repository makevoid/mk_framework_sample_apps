# frozen_string_literal: true

module SampleApp22
  class Claim < Sequel::Model(DB[:claims])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:text]
    end
  end
end
