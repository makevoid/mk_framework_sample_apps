# frozen_string_literal: true

module SampleApp29
  class GardensShowController < MK::Controller
    route do |r|
      Catalog.show(r, :gardens)
    end
  end
end
