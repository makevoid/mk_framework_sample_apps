# frozen_string_literal: true

module SampleApp28
  class InterventionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :interventions)
    end
  end
end
