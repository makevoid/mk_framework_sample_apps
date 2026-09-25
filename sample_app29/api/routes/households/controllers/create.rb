# frozen_string_literal: true

module SampleApp29
  class HouseholdsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :households)
    end
  end
end
