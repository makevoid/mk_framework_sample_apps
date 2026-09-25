# frozen_string_literal: true

module SampleApp24
  class ReviewDecisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :review_decisions)
    end
  end
end
