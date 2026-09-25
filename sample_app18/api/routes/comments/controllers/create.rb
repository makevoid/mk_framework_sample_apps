# frozen_string_literal: true

module SampleApp18
  # Handles comments requests for the create action.
  class CommentsCreateController < MK::Controller
    route do |r|
      Domain.comments_create(r)
    end
  end
end
