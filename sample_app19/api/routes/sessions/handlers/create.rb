# frozen_string_literal: true

module SampleApp19
  # Formats create responses for sessions.
  class SessionsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      Output.json(model)
    end
  end
end
