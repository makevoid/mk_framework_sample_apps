# frozen_string_literal: true

module SampleApp21
  class MaterialsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Material, :materials)
    end
  end
end
