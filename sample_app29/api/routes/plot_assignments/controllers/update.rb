# frozen_string_literal: true

module SampleApp29
  class PlotAssignmentsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :plot_assignments)
    end
  end
end
