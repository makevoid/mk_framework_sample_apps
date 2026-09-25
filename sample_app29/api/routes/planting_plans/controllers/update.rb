# frozen_string_literal: true

module SampleApp29
  class PlantingPlansUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :planting_plans)
    end
  end
end
