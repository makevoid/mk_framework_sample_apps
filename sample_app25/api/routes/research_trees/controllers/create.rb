# frozen_string_literal: true

module SampleApp25
  class ResearchTreesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :research_trees)
    end
  end
end
