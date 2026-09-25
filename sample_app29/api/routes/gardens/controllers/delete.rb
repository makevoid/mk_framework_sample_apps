# frozen_string_literal: true

module SampleApp29
  class GardensDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :gardens)
    end
  end
end
