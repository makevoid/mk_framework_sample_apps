# frozen_string_literal: true

module SampleApp29
  class PlotAssignmentsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :plot_assignments)
    end
  end
end
