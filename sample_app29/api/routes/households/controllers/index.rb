# frozen_string_literal: true

module SampleApp29
  class HouseholdsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :households)
    end
  end
end
