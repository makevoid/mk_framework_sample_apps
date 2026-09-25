# frozen_string_literal: true

module SampleApp33
  class Neighborhood < Sequel::Model(DB[:neighborhoods])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:name]
    end
  end
end
