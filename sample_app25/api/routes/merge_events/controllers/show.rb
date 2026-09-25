# frozen_string_literal: true

module SampleApp25
  class MergeEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :merge_events)
    end
  end
end
