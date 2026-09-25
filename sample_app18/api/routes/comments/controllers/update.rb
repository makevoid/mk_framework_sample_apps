# frozen_string_literal: true

module SampleApp18
  # Handles comments requests for the update action.
  class CommentsUpdateController < MK::Controller
    route do |r|
      Domain.comments_update(r)
    end
  end
end
