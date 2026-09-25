# frozen_string_literal: true

module SampleApp30
  class TerrainRevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :terrain_revisions)
    end
  end
end
