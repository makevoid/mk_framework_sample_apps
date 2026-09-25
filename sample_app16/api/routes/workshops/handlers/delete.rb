# frozen_string_literal: true

module SampleApp16
  # Formats delete responses for workshops.
  class WorkshopsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
