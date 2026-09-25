# frozen_string_literal: true

module SampleApp17
  # Handles groups requests for the update action.
  class GroupsUpdateController < MK::Controller
    route do |r|
      Ledger.write_group(r)
    end
  end
end
