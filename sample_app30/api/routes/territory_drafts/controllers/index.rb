# frozen_string_literal: true

module SampleApp30
  class TerritoryDraftsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :territory_drafts)
    end
  end
end
