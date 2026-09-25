# frozen_string_literal: true

module SampleApp33
  class SupplyProfilesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :supply_profiles)
    end
  end
end
