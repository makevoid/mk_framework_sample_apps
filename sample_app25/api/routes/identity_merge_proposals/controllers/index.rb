# frozen_string_literal: true

module SampleApp25
  class IdentityMergeProposalsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :identity_merge_proposals)
    end
  end
end
