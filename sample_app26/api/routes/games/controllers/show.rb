# frozen_string_literal: true

module SampleApp26
  class GamesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :games)
    end
  end
end
