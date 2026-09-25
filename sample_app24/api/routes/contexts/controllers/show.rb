# frozen_string_literal: true

module SampleApp24
  class ContextsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :contexts)
    end
  end
end
