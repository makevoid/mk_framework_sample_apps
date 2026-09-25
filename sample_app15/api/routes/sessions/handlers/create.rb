# frozen_string_literal: true

module SampleApp15
  # Formats create responses for sessions.
  class SessionsCreateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
