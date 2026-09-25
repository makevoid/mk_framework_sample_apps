# frozen_string_literal: true

module SampleApp32
  class ProjectsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :projects)
    end
  end
end
