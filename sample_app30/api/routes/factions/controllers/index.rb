# frozen_string_literal: true

module SampleApp30
  class FactionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :factions)
    end
  end
end
