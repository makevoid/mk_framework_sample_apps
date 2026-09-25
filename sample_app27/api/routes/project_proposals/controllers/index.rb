# frozen_string_literal: true

module SampleApp27
  class ProjectProposalsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :project_proposals)
    end
  end
end
