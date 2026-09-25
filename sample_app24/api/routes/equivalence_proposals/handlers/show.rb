# frozen_string_literal: true

module SampleApp24
  class EquivalenceProposalsShowHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
