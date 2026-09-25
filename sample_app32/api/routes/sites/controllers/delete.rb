# frozen_string_literal: true

module SampleApp32
  class SitesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :sites)
    end
  end
end
