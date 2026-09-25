# frozen_string_literal: true

module SampleApp30
  class TerritoryDraftsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :territory_drafts)
    end
  end
end
