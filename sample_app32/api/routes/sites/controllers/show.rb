# frozen_string_literal: true

module SampleApp32
  class SitesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :sites)
    end
  end
end
