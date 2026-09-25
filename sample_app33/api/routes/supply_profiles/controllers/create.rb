# frozen_string_literal: true

module SampleApp33
  class SupplyProfilesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :supply_profiles)
    end
  end
end
