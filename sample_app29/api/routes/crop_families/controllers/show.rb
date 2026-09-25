# frozen_string_literal: true

module SampleApp29
  class CropFamiliesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :crop_families)
    end
  end
end
