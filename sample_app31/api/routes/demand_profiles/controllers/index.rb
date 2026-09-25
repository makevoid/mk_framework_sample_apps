# frozen_string_literal: true

module SampleApp31
  class DemandProfilesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :demand_profiles)
    end
  end
end
