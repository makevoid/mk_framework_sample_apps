# frozen_string_literal: true

module SampleApp32
  class ProjectsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :projects)
    end
  end
end
