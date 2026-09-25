# frozen_string_literal: true

module SampleApp24
  class ContextsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :contexts)
    end
  end
end
