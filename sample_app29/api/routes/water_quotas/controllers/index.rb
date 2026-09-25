# frozen_string_literal: true

module SampleApp29
  class WaterQuotasIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :water_quotas)
    end
  end
end
