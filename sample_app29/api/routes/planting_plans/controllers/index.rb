# frozen_string_literal: true

module SampleApp29
  class PlantingPlansIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :planting_plans)
    end
  end
end
