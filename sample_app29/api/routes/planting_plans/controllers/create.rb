# frozen_string_literal: true

module SampleApp29
  class PlantingPlansCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :planting_plans)
    end
  end
end
