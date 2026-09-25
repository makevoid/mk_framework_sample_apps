# frozen_string_literal: true

module SampleApp18
  # Formats index responses for requests.
  class RequestsIndexHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
