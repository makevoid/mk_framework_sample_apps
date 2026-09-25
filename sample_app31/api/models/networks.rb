# frozen_string_literal: true

module SampleApp31
  class Network < Sequel::Model(DB[:networks])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:name]
    end
  end
end
