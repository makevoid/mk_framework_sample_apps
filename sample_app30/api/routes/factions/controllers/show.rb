# frozen_string_literal: true

module SampleApp30
  class FactionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :factions)
    end
  end
end
