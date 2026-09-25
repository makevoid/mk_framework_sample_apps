# frozen_string_literal: true

module SampleApp29
  class WaterQuotasCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :water_quotas)
    end
  end
end
