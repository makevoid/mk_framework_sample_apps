# frozen_string_literal: true

module SampleApp30
  class AtlasDraftsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :atlas_drafts)
    end
  end
end
