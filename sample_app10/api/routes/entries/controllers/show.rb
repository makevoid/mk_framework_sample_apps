# frozen_string_literal: true

module SampleApp10
  # Handles entries requests for the show action.
  class EntriesShowController < MK::Controller
    route do |r|
      entry = Entry.where(slug: r.path_params[:id], status: 'published').first or raise MK::NotFound
      { entry: Publishing.serialize(entry) }
    end
  end
end
