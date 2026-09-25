# frozen_string_literal: true

module SampleApp33
  class GeneratorsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :generators)
    end
  end
end
