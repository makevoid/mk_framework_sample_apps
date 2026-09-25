# frozen_string_literal: true

module SampleApp23
  class PlayersShowController < MK::Controller
    route do |r|
      Catalog.show(r, :players)
    end
  end
end
