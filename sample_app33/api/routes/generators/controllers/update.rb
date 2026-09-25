# frozen_string_literal: true

module SampleApp33
  class GeneratorsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :generators)
    end
  end
end
