# frozen_string_literal: true

module SampleApp29
  class GardensCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :gardens)
    end
  end
end
