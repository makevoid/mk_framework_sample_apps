# frozen_string_literal: true

module SampleApp21
  class AuditEventsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
