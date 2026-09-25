# frozen_string_literal: true

module SampleApp30
  class ChangeProposalsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :change_proposals)
    end
  end
end
