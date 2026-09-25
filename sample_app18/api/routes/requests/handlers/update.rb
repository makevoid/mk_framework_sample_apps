# frozen_string_literal: true

module SampleApp18
  # Formats update responses for requests.
  class RequestsUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
