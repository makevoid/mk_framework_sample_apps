# frozen_string_literal: true

module SampleApp28
  class WorldsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :worlds)
    end
  end
end
