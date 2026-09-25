# frozen_string_literal: true

module SampleApp29
  class PlantingPlansShowController < MK::Controller
    route do |r|
      Catalog.show(r, :planting_plans)
    end
  end
end
