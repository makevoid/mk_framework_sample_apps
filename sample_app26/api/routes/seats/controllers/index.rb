# frozen_string_literal: true

module SampleApp26
  class SeatsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :seats)
    end
  end
end
