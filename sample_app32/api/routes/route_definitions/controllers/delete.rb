# frozen_string_literal: true

module SampleApp32
  class RouteDefinitionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :route_definitions)
    end
  end
end
