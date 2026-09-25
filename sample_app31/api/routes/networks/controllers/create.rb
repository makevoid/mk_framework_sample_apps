# frozen_string_literal: true

module SampleApp31
  class NetworksCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :networks)
    end
  end
end
