# frozen_string_literal: true

module SampleApp28
  class SpeciesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :species)
    end
  end
end
