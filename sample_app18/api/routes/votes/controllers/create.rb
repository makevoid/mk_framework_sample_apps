# frozen_string_literal: true

module SampleApp18
  # Handles votes requests for the create action.
  class VotesCreateController < MK::Controller
    route do |r|
      Domain.votes_create(r)
    end
  end
end
