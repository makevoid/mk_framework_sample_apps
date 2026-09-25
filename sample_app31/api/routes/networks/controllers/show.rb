# frozen_string_literal: true

module SampleApp31
  class NetworksShowController < MK::Controller
    route do |r|
      Catalog.show(r, :networks)
    end
  end
end
