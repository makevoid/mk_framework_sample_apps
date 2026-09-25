# frozen_string_literal: true

module SampleApp26
  class ObservationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :observations)
    end
  end
end
