# frozen_string_literal: true

module SampleApp23
  class ResultDecision < Sequel::Model(DB[:result_decisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:reviewer, :reason]
    end
  end
end
