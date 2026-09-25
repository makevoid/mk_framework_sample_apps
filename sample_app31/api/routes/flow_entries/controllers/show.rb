# frozen_string_literal: true

module SampleApp31
  class FlowEntriesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :flow_entries)
    end
  end
end
