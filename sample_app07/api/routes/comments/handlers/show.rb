# frozen_string_literal: true

module SampleApp7
  # Formats show responses for comments.
  class CommentsShowHandler < MK::Handler
    handler do |r|
      model.slice(*Comment.public_attributes_list)
    end
  end
end
