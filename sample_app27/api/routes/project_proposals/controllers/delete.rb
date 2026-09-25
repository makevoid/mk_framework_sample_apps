# frozen_string_literal: true

module SampleApp27
  class ProjectProposalsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :project_proposals)
    end
  end
end
