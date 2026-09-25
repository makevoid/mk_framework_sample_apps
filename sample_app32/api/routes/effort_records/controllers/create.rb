# frozen_string_literal: true

module SampleApp32
  class EffortRecordsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :effort_records)
    end
  end
end
