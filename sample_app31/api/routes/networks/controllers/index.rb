# frozen_string_literal: true

module SampleApp31
  class NetworksIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :networks)
    end
  end
end
