# frozen_string_literal: true

module SampleApp24
  class PhotographsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :photographs)
    end
  end
end
