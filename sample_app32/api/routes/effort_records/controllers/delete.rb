# frozen_string_literal: true

module SampleApp32
  class EffortRecordsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :effort_records)
    end
  end
end
