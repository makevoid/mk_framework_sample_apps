# frozen_string_literal: true

module SampleApp32
  class IdentificationProposalsCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
