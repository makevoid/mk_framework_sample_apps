# frozen_string_literal: true

module SampleApp24
  class FindsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :finds)
    end
  end
end
