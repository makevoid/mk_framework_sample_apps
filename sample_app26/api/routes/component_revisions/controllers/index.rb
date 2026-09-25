# frozen_string_literal: true

module SampleApp26
  class ComponentRevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :component_revisions)
    end
  end
end
