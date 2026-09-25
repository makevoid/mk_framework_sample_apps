# frozen_string_literal: true

module SampleApp30
  class ChangeProposalsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :change_proposals)
    end
  end
end
