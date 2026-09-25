# frozen_string_literal: true

module SampleApp32
  class SitesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :sites)
    end
  end
end
