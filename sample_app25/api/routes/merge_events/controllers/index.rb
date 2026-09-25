# frozen_string_literal: true

module SampleApp25
  class MergeEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :merge_events)
    end
  end
end
