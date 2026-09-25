# frozen_string_literal: true

module SampleApp27
  class RoundsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :rounds)
    end
  end
end
