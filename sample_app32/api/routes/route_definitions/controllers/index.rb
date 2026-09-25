# frozen_string_literal: true

module SampleApp32
  class RouteDefinitionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :route_definitions)
    end
  end
end
