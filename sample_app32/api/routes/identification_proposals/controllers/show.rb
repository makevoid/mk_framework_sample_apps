# frozen_string_literal: true

module SampleApp32
  class IdentificationProposalsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :identification_proposals)
    end
  end
end
