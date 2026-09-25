# frozen_string_literal: true

module SampleApp28
  class SpeciesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :species)
    end
  end
end
