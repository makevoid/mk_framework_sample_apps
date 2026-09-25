# frozen_string_literal: true

module SampleApp24
  class SitesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :sites)
    end
  end
end
