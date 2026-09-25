# frozen_string_literal: true

module SampleApp23
  class CompetitionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :competitions)
    end
  end
end
