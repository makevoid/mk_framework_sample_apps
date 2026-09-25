# frozen_string_literal: true

module SampleApp18
  # Formats delete responses for comments.
  class CommentsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
