# frozen_string_literal: true

module SampleApp32
  class ProjectsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :projects)
    end
  end
end
