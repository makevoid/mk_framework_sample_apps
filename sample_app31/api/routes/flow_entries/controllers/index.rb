# frozen_string_literal: true

module SampleApp31
  class FlowEntriesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :flow_entries)
    end
  end
end
