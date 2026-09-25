# frozen_string_literal: true

module SampleApp28
  class WorldsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :worlds)
    end
  end
end
