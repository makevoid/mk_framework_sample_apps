# frozen_string_literal: true

module SampleApp26
  class ComponentRevisionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :component_revisions)
    end
  end
end
