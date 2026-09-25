# frozen_string_literal: true

module SampleApp18
  # Formats update responses for comments.
  class CommentsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
