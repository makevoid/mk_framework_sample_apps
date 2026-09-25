# frozen_string_literal: true

module SampleApp29
  class HouseholdsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :households)
    end
  end
end
