# frozen_string_literal: true

module SampleApp26
  class ComponentRevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :component_revisions)
    end
  end
end
