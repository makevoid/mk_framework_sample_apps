# frozen_string_literal: true

module SampleApp24
  class FindLocationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :find_locations)
    end
  end
end
