# frozen_string_literal: true

module SampleApp7
  # Formats delete responses for comments.
  class CommentsDeleteHandler < MK::Handler
    handler do |r|
      { message: 'Comment deleted successfully', comment: model.slice(*Comment.public_attributes_list) }
    end
  end
end
