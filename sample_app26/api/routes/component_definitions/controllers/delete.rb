# frozen_string_literal: true

module SampleApp26
  class ComponentDefinitionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :component_definitions)
    end
  end
end
