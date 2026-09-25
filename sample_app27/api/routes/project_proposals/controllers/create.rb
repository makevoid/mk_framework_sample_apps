# frozen_string_literal: true

module SampleApp27
  class ProjectProposalsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :project_proposals)
    end
  end
end
