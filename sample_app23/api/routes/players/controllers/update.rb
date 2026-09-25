# frozen_string_literal: true

module SampleApp23
  class PlayersUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :players)
    end
  end
end
