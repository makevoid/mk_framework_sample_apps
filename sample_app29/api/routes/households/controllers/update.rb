# frozen_string_literal: true

module SampleApp29
  class HouseholdsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :households)
    end
  end
end
