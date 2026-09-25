# frozen_string_literal: true

module SampleApp23
  class ResultSubmission < Sequel::Model(DB[:result_submissions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:submitted_by]
      errors.add(:home_score, 'must be 0–99') unless (0..99).cover?(home_score.to_i)
      errors.add(:away_score, 'must be 0–99') unless (0..99).cover?(away_score.to_i)
    end
  end
end
