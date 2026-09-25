# frozen_string_literal: true

module SampleApp23
  class CompetitionReview < Sequel::Model(DB[:competition_reviews])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
    def validate
      super
      validates_presence [:reason]
    end
  end
end
