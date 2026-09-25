# frozen_string_literal: true

module SampleApp24
  class ContextsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :contexts)
    end
  end
end
