# frozen_string_literal: true

module SampleApp31
  class DemandProfilesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :demand_profiles)
    end
  end
end
