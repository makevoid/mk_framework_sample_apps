# frozen_string_literal: true

module SampleApp25
  class ReviewDecision < Sequel::Model(DB[:review_decisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:decision, :reviewer, :notes, :evidence, :fingerprint]
    end
  end
end
