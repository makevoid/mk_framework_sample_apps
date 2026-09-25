# frozen_string_literal: true

module SampleApp17
  # Handles participants requests for the delete action.
  class ParticipantsDeleteController < MK::Controller
    route do |r|
      Ledger.delete_participant(r)
    end
  end
end
