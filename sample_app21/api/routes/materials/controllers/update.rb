# frozen_string_literal: true

module SampleApp21
  class MaterialsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, Material, :materials)
    end
  end
end
