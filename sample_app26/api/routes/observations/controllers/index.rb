# frozen_string_literal: true

module SampleApp26
  class ObservationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :observations)
    end
  end
end
