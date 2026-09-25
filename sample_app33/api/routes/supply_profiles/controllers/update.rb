# frozen_string_literal: true

module SampleApp33
  class SupplyProfilesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :supply_profiles)
    end
  end
end
