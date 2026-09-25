# frozen_string_literal: true

module SampleApp26
  class GamesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :games)
    end
  end
end
