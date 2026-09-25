# frozen_string_literal: true

module SampleApp31
  class AllocationRulesUpdateHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      Output.json(model)
    end
  end
end
