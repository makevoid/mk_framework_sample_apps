# frozen_string_literal: true

module SampleApp28
  class SpeciesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :species)
    end
  end
end
