# frozen_string_literal: true

module SampleApp22
  class ClaimSourcesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :claim_sources)
    end
  end
end
