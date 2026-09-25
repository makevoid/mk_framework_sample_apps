# frozen_string_literal: true

module SampleApp23
  class CompetitionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :competitions)
    end
  end
end
