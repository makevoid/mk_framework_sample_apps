# frozen_string_literal: true

module SampleApp21
  class MaterialsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, Material, :materials)
    end
  end
end
