# frozen_string_literal: true

module SampleApp20
  # Handles growth entries requests for the delete action.
  class GrowthEntriesDeleteController < MK::Controller
    route do |r|
      Domain.growth_entries_delete(r)
    end
  end
end
