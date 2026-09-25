# frozen_string_literal: true

module SampleApp32
  class SitesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :sites)
    end
  end
end
