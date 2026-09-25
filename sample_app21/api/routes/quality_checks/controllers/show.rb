# frozen_string_literal: true

module SampleApp21
  class QualityChecksShowController < MK::Controller
    route do |r|
      Catalog.show(r, QualityCheck, :quality_checks)
    end
  end
end
