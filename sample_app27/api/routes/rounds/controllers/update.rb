# frozen_string_literal: true

module SampleApp27
  class RoundsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :rounds)
    end
  end
end
