# frozen_string_literal: true

module SampleApp21
  class ComponentsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, Component, :components)
    end
  end
end
