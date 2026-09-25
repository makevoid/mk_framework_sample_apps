# frozen_string_literal: true

module SampleApp29
  class GardensUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :gardens)
    end
  end
end
