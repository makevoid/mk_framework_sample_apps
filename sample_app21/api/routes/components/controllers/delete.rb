# frozen_string_literal: true

module SampleApp21
  class ComponentsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, Component, :components)
    end
  end
end
