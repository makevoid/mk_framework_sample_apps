# frozen_string_literal: true

module SampleApp17
  # Handles groups requests for the show action.
  class GroupsShowController < MK::Controller
    route do |r|
      Ledger.show(r)
    end
  end
end
