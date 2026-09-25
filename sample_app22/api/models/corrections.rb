# frozen_string_literal: true

module SampleApp22
  class Correction < Sequel::Model(DB[:corrections])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true

    def validate
      super
      validates_presence [:reason]
    end
  end
end
