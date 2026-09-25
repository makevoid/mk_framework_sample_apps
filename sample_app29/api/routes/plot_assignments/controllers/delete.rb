# frozen_string_literal: true

module SampleApp29
  class PlotAssignmentsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :plot_assignments)
    end
  end
end
