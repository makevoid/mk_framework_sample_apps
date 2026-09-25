# frozen_string_literal: true

module SampleApp27
  class ProjectProposalsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :project_proposals)
    end
  end
end
