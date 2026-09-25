# frozen_string_literal: true

module SampleApp25
  class IdentityMergeProposalsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
