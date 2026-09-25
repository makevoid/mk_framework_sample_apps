# frozen_string_literal: true

module SampleApp32
  class ProjectsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :projects)
    end
  end
end
