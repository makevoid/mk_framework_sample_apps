# frozen_string_literal: true

module SampleApp24
  class EquivalenceProposalsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :equivalence_proposals)
    end
  end
end
