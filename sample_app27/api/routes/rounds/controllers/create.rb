# frozen_string_literal: true

module SampleApp27
  class RoundsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :rounds)
    end
  end
end
