# frozen_string_literal: true

module SampleApp30
  class AtlasDraftsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :atlas_drafts)
    end
  end
end
