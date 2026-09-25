# frozen_string_literal: true

module SampleApp21
  class ComponentsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Component, :components)
    end
  end
end
