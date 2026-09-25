# frozen_string_literal: true

module SampleApp26
  class GamesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :games)
    end
  end
end
