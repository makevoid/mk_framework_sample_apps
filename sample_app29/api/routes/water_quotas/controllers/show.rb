# frozen_string_literal: true

module SampleApp29
  class WaterQuotasShowController < MK::Controller
    route do |r|
      Catalog.show(r, :water_quotas)
    end
  end
end
