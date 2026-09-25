# frozen_string_literal: true

module SampleApp30
  class TerritoryDraftsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :territory_drafts)
    end
  end
end
