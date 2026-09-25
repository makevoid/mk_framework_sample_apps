# frozen_string_literal: true

module SampleApp21
  class MaterialsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, Material, :materials)
    end
  end
end
