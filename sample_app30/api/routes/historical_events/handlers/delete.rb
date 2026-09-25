# frozen_string_literal: true

module SampleApp30
  class HistoricalEventsDeleteHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      Output.json(model)
    end
  end
end
