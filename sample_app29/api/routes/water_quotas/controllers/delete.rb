# frozen_string_literal: true

module SampleApp29
  class WaterQuotasDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :water_quotas)
    end
  end
end
