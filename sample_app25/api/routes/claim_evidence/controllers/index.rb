# frozen_string_literal: true

module SampleApp25
  class ClaimEvidenceIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :claim_evidence)
    end
  end
end
