# frozen_string_literal: true

module SampleApp23
  class CompetitionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :competitions)
    end
  end
end
