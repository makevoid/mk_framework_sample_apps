# frozen_string_literal: true

module SampleApp21
  class ComponentsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Component, :components)
    end
  end
end
