# frozen_string_literal: true

module SampleApp30
  class TerrainRevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :terrain_revisions)
    end
  end
end
