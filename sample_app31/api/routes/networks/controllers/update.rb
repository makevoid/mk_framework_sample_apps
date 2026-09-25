# frozen_string_literal: true

module SampleApp31
  class NetworksUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :networks)
    end
  end
end
