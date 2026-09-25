# frozen_string_literal: true

module SampleApp17
  # Handles groups requests for the create action.
  class GroupsCreateController < MK::Controller
    route do |r|
      Ledger.write_group(r, create: true)
    end
  end
end
