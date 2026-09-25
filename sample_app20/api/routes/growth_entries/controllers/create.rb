# frozen_string_literal: true

module SampleApp20
  # Handles growth entries requests for the create action.
  class GrowthEntriesCreateController < MK::Controller
    route do |r|
      Domain.growth_entries_create(r)
    end
  end
end
