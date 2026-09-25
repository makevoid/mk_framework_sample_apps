# frozen_string_literal: true

module SampleApp31
  class NetworksDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :networks)
    end
  end
end
