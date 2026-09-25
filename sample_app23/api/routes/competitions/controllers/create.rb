# frozen_string_literal: true

module SampleApp23
  class CompetitionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :competitions)
    end
  end
end
