# frozen_string_literal: true

module SampleApp24
  class EquivalenceProposalsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :equivalence_proposals)
    end
  end
end
