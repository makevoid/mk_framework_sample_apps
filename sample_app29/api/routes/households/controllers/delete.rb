# frozen_string_literal: true

module SampleApp29
  class HouseholdsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :households)
    end
  end
end
