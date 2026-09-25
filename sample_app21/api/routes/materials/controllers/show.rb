# frozen_string_literal: true

module SampleApp21
  class MaterialsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Material, :materials)
    end
  end
end
