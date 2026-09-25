# frozen_string_literal: true

module SampleApp30
  class AtlasDraftsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :atlas_drafts)
    end
  end
end
