# frozen_string_literal: true

module SampleApp21
  class QualityChecksIndexController < MK::Controller
    route do |r|
      Catalog.index(r, QualityCheck, :quality_checks)
    end
  end
end
