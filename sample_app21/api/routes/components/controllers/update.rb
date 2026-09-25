# frozen_string_literal: true

module SampleApp21
  class ComponentsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, Component, :components)
    end
  end
end
