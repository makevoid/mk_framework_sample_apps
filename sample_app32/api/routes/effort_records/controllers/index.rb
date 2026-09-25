# frozen_string_literal: true

module SampleApp32
  class EffortRecordsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :effort_records)
    end
  end
end
