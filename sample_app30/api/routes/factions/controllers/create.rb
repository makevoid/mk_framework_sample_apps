# frozen_string_literal: true

module SampleApp30
  class FactionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :factions)
    end
  end
end
