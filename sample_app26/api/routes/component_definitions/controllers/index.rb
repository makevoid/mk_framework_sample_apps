# frozen_string_literal: true

module SampleApp26
  class ComponentDefinitionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :component_definitions)
    end
  end
end
