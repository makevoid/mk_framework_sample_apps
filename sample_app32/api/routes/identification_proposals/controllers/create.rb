# frozen_string_literal: true

module SampleApp32
  class IdentificationProposalsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :identification_proposals)
    end
  end
end
