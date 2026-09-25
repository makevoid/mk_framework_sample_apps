# frozen_string_literal: true

module SampleApp10
  # Handles admin entries requests for the delete action.
  class AdminEntriesDeleteController < MK::Controller
    route do |r|
      Entry[r.path_params.fetch(:id)] or raise MK::NotFound
    end
  end
end
