# frozen_string_literal: true

module SampleApp30
  class AtlasDraftsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :atlas_drafts)
    end
  end
end
