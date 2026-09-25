# frozen_string_literal: true

module SampleApp29
  class SeasonsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :seasons)
    end
  end
end
