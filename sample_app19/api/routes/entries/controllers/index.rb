# frozen_string_literal: true

module SampleApp19
  # Handles entries requests for the index action.
  class EntriesIndexController < MK::Controller
    route do |r|
      Domain.entries_index(r)
    end
  end
end
