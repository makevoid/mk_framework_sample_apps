# frozen_string_literal: true

module SampleApp32
  class RouteDefinitionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :route_definitions)
    end
  end
end
