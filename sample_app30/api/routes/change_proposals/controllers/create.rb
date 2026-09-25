# frozen_string_literal: true

module SampleApp30
  class ChangeProposalsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :change_proposals)
    end
  end
end
