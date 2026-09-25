# frozen_string_literal: true

module SampleApp26
  class RulesetRevision < Sequel::Model(DB[:ruleset_revisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :text, :scoring_label]
    end
  end
end
