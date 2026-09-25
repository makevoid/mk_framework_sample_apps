# frozen_string_literal: true

module SampleApp22
  class MediaAssetsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :media_assets)
    end
  end
end
