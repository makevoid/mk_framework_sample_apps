# frozen_string_literal: true

module SampleApp19
  # Handles entries requests for the show action.
  class EntriesShowController < MK::Controller
    route do |r|
      Domain.entries_show(r)
    end
  end
end
