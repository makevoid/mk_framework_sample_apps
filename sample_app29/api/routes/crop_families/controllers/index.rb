# frozen_string_literal: true

module SampleApp29
  class CropFamiliesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :crop_families)
    end
  end
end
