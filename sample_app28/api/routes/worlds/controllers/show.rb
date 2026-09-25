# frozen_string_literal: true

module SampleApp28
  class WorldsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :worlds)
    end
  end
end
