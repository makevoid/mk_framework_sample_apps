# frozen_string_literal: true

module SampleApp23
  class PlayersDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :players)
    end
  end
end
