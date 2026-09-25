# frozen_string_literal: true

module SampleApp23
  class CompetitionReviewsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :competition_reviews)
    end
  end
end
