# frozen_string_literal: true

module SampleApp24
  class ContextsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :contexts)
    end
  end
end
