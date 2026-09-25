# frozen_string_literal: true

module SampleApp31
  class DemandProfilesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :demand_profiles)
    end
  end
end
