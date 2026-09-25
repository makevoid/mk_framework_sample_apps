# frozen_string_literal: true

module SampleApp10
  # Handles admin entries requests for the index action.
  class AdminEntriesIndexController < MK::Controller
    route do |r|
      Publishing.list(r, admin: true)
    end
  end
end
