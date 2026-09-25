# frozen_string_literal: true

module SampleApp24
  class ReviewDecision < Sequel::Model(DB[:review_decisions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_presence [:target_type, :decision, :reviewer, :notes]
    end
  end
end
