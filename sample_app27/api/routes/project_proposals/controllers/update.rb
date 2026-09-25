# frozen_string_literal: true

module SampleApp27
  class ProjectProposalsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :project_proposals)
    end
  end
end
