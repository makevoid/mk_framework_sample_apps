# frozen_string_literal: true

module SampleApp25
  class ResearchTreesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :research_trees)
    end
  end
end
