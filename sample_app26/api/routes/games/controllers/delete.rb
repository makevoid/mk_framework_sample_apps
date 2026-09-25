# frozen_string_literal: true

module SampleApp26
  class GamesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :games)
    end
  end
end
