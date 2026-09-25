# frozen_string_literal: true

module SampleApp30
  class ChangeProposalsShowHandler < MK::Handler
    handler do |r|
      r.response.status = 200
      Output.json(model)
    end
  end
end
