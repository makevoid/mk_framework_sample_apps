# frozen_string_literal: true

module SampleApp26
  class SeatsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :seats)
    end
  end
end
