# frozen_string_literal: true

module SampleApp32
  class EffortRecordsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :effort_records)
    end
  end
end
