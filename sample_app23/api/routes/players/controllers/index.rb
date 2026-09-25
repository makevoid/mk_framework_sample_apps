# frozen_string_literal: true

module SampleApp23
  class PlayersIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :players)
    end
  end
end
