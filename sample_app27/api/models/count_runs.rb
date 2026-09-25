# frozen_string_literal: true

module SampleApp27
  class CountRun < Sequel::Model(DB[:count_runs])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:fingerprint, :inputs]
    end
  end
end
