# frozen_string_literal: true

module SampleApp29
  class CropFamiliesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :crop_families)
    end
  end
end
