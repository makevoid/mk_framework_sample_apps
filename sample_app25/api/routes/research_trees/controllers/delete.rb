# frozen_string_literal: true

module SampleApp25
  class ResearchTreesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :research_trees)
    end
  end
end
