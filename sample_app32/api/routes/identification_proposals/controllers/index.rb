# frozen_string_literal: true

module SampleApp32
  class IdentificationProposalsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :identification_proposals)
    end
  end
end
