# frozen_string_literal: true

module SampleApp23
  class PlayersCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :players)
    end
  end
end
