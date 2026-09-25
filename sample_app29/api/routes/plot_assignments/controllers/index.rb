# frozen_string_literal: true

module SampleApp29
  class PlotAssignmentsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :plot_assignments)
    end
  end
end
