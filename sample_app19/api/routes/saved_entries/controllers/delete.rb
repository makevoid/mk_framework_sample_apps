# frozen_string_literal: true

module SampleApp19
  # Handles saved entries requests for the delete action.
  class SavedEntriesDeleteController < MK::Controller
    route do |r|
      Domain.saved_entries_delete(r)
    end
  end
end
