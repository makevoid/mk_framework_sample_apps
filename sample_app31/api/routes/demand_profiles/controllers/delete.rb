# frozen_string_literal: true

module SampleApp31
  class DemandProfilesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :demand_profiles)
    end
  end
end
