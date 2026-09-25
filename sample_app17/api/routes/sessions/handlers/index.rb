# frozen_string_literal: true

module SampleApp17
  # Formats index responses for sessions.
  class SessionsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
