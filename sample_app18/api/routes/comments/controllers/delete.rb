# frozen_string_literal: true

module SampleApp18
  # Handles comments requests for the delete action.
  class CommentsDeleteController < MK::Controller
    route do |r|
      Domain.comments_delete(r)
    end
  end
end
