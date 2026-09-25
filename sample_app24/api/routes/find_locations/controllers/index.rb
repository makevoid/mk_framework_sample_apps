# frozen_string_literal: true

module SampleApp24
  class FindLocationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :find_locations)
    end
  end
end
