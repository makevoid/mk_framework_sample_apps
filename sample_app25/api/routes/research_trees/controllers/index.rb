# frozen_string_literal: true

module SampleApp25
  class ResearchTreesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :research_trees)
    end
  end
end
