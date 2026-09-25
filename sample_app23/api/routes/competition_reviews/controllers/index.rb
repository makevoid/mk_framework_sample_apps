# frozen_string_literal: true

module SampleApp23
  class CompetitionReviewsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :competition_reviews)
    end
  end
end
