# frozen_string_literal: true

module SampleApp28
  class RuleRevision < Sequel::Model(DB[:rule_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title]
    end
  end
end
