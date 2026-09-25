# frozen_string_literal: true

module SampleApp32
  class ReviewDecisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :review_decisions)
    end
  end
end
