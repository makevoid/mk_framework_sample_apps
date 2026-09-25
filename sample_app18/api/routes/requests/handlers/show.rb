# frozen_string_literal: true

module SampleApp18
  # Formats show responses for requests.
  class RequestsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
