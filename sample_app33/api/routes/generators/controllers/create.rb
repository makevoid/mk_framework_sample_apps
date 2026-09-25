# frozen_string_literal: true

module SampleApp33
  class GeneratorsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :generators)
    end
  end
end
