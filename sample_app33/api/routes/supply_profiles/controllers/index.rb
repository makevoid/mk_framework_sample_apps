# frozen_string_literal: true

module SampleApp33
  class SupplyProfilesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :supply_profiles)
    end
  end
end
