# frozen_string_literal: true

module SampleApp29
  class CropFamiliesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :crop_families)
    end
  end
end
