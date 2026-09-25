# frozen_string_literal: true

module SampleApp25
  class ClaimEvidenceShowController < MK::Controller
    route do |r|
      Catalog.show(r, :claim_evidence)
    end
  end
end
