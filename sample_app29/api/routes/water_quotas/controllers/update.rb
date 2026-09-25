# frozen_string_literal: true

module SampleApp29
  class WaterQuotasUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :water_quotas)
    end
  end
end
