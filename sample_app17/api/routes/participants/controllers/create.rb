# frozen_string_literal: true

module SampleApp17
  # Handles participants requests for the create action.
  class ParticipantsCreateController < MK::Controller
    route do |r|
      Ledger.participant(r)
    end
  end
end
