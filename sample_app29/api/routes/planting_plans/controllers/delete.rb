# frozen_string_literal: true

module SampleApp29
  class PlantingPlansDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :planting_plans)
    end
  end
end
