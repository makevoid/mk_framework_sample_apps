# frozen_string_literal: true

module SampleApp27
  class EligibilityDecisionsShowHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      Output.json(model)
    end
  end
end
