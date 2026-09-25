# frozen_string_literal: true

module SampleApp29
  class CropFamiliesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :crop_families)
    end
  end
end
