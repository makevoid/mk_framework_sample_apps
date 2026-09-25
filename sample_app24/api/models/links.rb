# frozen_string_literal: true

module SampleApp24
  class Link < Sequel::Model(DB[:links])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:notes]
    end
  end
end
