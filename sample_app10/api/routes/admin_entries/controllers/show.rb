# frozen_string_literal: true

module SampleApp10
  # Handles admin entries requests for the show action.
  class AdminEntriesShowController < MK::Controller
    route do |r|
      entry = Entry[r.path_params[:id]] or raise MK::NotFound
      { entry: Publishing.serialize(entry, admin: true) }
    end
  end
end
