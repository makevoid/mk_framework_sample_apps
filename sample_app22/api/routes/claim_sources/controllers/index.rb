# frozen_string_literal: true

module SampleApp22
  class ClaimSourcesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :claim_sources)
    end
  end
end
