# frozen_string_literal: true

module SampleApp32
  class RouteDefinitionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :route_definitions)
    end
  end
end
