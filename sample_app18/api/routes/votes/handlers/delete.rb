# frozen_string_literal: true

module SampleApp18
  # Formats delete responses for votes.
  class VotesDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
