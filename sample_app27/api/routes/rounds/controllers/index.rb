# frozen_string_literal: true

module SampleApp27
  class RoundsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :rounds)
    end
  end
end
