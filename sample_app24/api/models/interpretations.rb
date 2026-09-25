# frozen_string_literal: true

module SampleApp24
  class Interpretation < Sequel::Model(DB[:interpretations])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:title, :narrative, :evidence, :fingerprint]
    end
  end
end
