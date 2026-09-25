# frozen_string_literal: true

module SampleApp19
  # Handles saved entries requests for the create action.
  class SavedEntriesCreateController < MK::Controller
    route do |r|
      Domain.saved_entries_create(r)
    end
  end
end
