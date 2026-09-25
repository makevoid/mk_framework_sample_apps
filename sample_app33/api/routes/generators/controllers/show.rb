# frozen_string_literal: true

module SampleApp33
  class GeneratorsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :generators)
    end
  end
end
