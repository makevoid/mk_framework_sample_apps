# frozen_string_literal: true

module SampleApp29
  class GardensIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :gardens)
    end
  end
end
