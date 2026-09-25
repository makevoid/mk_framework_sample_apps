# frozen_string_literal: true

module SampleApp27
  class RoundsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :rounds)
    end
  end
end
