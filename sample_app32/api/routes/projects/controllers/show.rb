# frozen_string_literal: true

module SampleApp32
  class ProjectsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :projects)
    end
  end
end
