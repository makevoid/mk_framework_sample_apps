# frozen_string_literal: true

module SampleApp24
  class SitesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :sites)
    end
  end
end
