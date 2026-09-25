# frozen_string_literal: true

module SampleApp24
  class SitesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :sites)
    end
  end
end
