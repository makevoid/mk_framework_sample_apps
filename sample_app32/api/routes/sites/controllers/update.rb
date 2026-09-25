# frozen_string_literal: true

module SampleApp32
  class SitesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :sites)
    end
  end
end
