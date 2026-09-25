# frozen_string_literal: true

module SampleApp25
  class ResearchTreesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :research_trees)
    end
  end
end
