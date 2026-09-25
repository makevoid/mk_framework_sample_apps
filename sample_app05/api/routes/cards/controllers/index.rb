# frozen_string_literal: true

module SampleApp5
  class CardsIndexController < MK::Controller
    route do |r|
      page = r.page
      Card.order(:id).limit(page[:limit], page[:offset])
    end
  end
end
