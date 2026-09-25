# frozen_string_literal: true

module SampleApp18
  # Handles votes requests for the delete action.
  class VotesDeleteController < MK::Controller
    route do |r|
      Domain.votes_delete(r)
    end
  end
end
