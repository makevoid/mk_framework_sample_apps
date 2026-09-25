# frozen_string_literal: true

module SampleApp28
  class SpeciesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :species)
    end
  end
end
