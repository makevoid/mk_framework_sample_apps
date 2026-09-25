# frozen_string_literal: true

module SampleApp29
  class SeasonsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :seasons)
    end
  end
end
