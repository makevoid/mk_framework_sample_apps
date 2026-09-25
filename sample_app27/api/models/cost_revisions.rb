# frozen_string_literal: true

module SampleApp27
  class CostRevision < Sequel::Model(DB[:cost_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:notes]
    end
  end
end
