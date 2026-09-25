# frozen_string_literal: true

module SampleApp31
  class DemandProfilesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :demand_profiles)
    end
  end
end
