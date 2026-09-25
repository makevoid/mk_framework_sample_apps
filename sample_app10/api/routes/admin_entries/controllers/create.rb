# frozen_string_literal: true

module SampleApp10
  # Handles admin entries requests for the create action.
  class AdminEntriesCreateController < MK::Controller
    route do |r|
      Publishing.save(r)
    end
  end
end
