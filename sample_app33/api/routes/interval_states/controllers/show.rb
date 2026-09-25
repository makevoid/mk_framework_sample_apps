# frozen_string_literal: true

module SampleApp33
  class IntervalStatesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :interval_states)
    end
  end
end
