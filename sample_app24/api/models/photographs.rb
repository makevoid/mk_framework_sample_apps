# frozen_string_literal: true

module SampleApp24
  class Photograph < Sequel::Model(DB[:photographs])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:asset_key, :caption, :credit]
    end
  end
end
