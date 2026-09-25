# frozen_string_literal: true

module SampleApp26
  class ComponentDefinitionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :component_definitions)
    end
  end
end
