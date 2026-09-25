# frozen_string_literal: true

module SampleApp30
  class WorldsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :worlds)
    end
  end
end
