# frozen_string_literal: true

module SampleApp30
  class WorldsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :worlds)
    end
  end
end
