# frozen_string_literal: true

module SampleApp16
  # Formats create responses for workshops.
  class WorkshopsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
