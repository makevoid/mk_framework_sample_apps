# frozen_string_literal: true

module SampleApp23
  class CompetitionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :competitions)
    end
  end
end
