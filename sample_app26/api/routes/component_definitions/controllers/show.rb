# frozen_string_literal: true

module SampleApp26
  class ComponentDefinitionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :component_definitions)
    end
  end
end
