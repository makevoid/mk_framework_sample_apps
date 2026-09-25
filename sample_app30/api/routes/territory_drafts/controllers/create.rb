# frozen_string_literal: true

module SampleApp30
  class TerritoryDraftsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :territory_drafts)
    end
  end
end
