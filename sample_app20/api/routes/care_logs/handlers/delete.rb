# frozen_string_literal: true

module SampleApp20
  # Formats delete responses for care logs.
  class CareLogsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
