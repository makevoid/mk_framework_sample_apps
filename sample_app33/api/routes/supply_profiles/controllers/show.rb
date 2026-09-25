# frozen_string_literal: true

module SampleApp33
  class SupplyProfilesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :supply_profiles)
    end
  end
end
