# frozen_string_literal: true

module SampleApp33
  class IntervalStatesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :interval_states)
    end
  end
end
