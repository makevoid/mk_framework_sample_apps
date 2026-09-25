# frozen_string_literal: true

module SampleApp24
  class PhotographsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :photographs)
    end
  end
end
