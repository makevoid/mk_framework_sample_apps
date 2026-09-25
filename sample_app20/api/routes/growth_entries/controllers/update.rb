# frozen_string_literal: true

module SampleApp20
  # Handles growth entries requests for the update action.
  class GrowthEntriesUpdateController < MK::Controller
    route do |r|
      Domain.growth_entries_update(r)
    end
  end
end
