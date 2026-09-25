# frozen_string_literal: true

module SampleApp30
  class AtlasDraftsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :atlas_drafts)
    end
  end
end
