# frozen_string_literal: true

module SampleApp10
  # Handles entries requests for the index action.
  class EntriesIndexController < MK::Controller
    route do |r|
      Publishing.list(r)
    end
  end
end
