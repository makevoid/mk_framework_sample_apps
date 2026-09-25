# frozen_string_literal: true

module SampleApp17
  # Handles groups requests for the delete action.
  class GroupsDeleteController < MK::Controller
    route do |r|
      Ledger.delete_group(r)
    end
  end
end
