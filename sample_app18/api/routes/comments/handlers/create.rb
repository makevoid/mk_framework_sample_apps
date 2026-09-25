# frozen_string_literal: true

module SampleApp18
  # Formats create responses for comments.
  class CommentsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
