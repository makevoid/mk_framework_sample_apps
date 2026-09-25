# frozen_string_literal: true

module SampleApp25
  class IdentityMergeProposalsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :identity_merge_proposals)
    end
  end
end
