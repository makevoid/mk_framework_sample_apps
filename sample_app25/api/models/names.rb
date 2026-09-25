# frozen_string_literal: true

module SampleApp25
  class Name < Sequel::Model(DB[:names])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:text, :kind, :notes]
    end
  end
end
