# frozen_string_literal: true

module SampleApp28
  class InterventionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :interventions)
    end
  end
end
