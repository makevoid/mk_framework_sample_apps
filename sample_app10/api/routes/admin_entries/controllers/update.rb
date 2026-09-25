# frozen_string_literal: true

module SampleApp10
  # Handles admin entries requests for the update action.
  class AdminEntriesUpdateController < MK::Controller
    route do |r|
      Publishing.save(r, id: r.path_params[:id])
    end
  end
end
