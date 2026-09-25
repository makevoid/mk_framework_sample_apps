# frozen_string_literal: true

module SampleApp16
  # Formats create responses for sessions.
  class SessionsCreateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
