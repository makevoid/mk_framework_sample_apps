# frozen_string_literal: true

module SampleApp29
  class PlotAssignmentsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :plot_assignments)
    end
  end
end
