# frozen_string_literal: true

module SampleApp32
  class EffortRecordsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :effort_records)
    end
  end
end
