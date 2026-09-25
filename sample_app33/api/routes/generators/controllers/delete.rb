# frozen_string_literal: true

module SampleApp33
  class GeneratorsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :generators)
    end
  end
end
