# frozen_string_literal: true

module SampleApp32
  class RouteDefinitionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :route_definitions)
    end
  end
end
