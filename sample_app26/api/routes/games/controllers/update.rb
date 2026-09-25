# frozen_string_literal: true

module SampleApp26
  class GamesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :games)
    end
  end
end
