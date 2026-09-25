# frozen_string_literal: true

module SampleApp30
  class TerritoryDraftsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :territory_drafts)
    end
  end
end
