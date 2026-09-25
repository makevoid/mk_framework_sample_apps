# frozen_string_literal: true

module SampleApp28
  class WorldsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :worlds)
    end
  end
end
