# frozen_string_literal: true

module SampleApp26
  class TestQuestion < Sequel::Model(DB[:test_questions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:prompt]
    end
  end
end
