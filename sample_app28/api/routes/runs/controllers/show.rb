# frozen_string_literal: true

module SampleApp28
  class RunsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :runs)
    end
  end
end
