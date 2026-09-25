# frozen_string_literal: true

module SampleApp17
  # Handles groups requests for the index action.
  class GroupsIndexController < MK::Controller
    route do |r|
      Ledger.groups(r)
    end
  end
end
