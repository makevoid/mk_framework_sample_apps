# frozen_string_literal: true

module SampleApp22
  class MediaAssetsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :media_assets)
    end
  end
end
