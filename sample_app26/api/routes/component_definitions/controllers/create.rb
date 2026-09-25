# frozen_string_literal: true

module SampleApp26
  class ComponentDefinitionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :component_definitions)
    end
  end
end
