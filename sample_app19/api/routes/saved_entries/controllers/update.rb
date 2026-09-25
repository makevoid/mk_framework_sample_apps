# frozen_string_literal: true

module SampleApp19
  # Handles saved entries requests for the update action.
  class SavedEntriesUpdateController < MK::Controller
    route do |r|
      Domain.saved_entries_update(r)
    end
  end
end
