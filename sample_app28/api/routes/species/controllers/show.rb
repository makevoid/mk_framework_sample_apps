# frozen_string_literal: true

module SampleApp28
  class SpeciesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :species)
    end
  end
end
