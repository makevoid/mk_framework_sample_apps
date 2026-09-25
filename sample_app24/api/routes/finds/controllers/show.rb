# frozen_string_literal: true

module SampleApp24
  class FindsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :finds)
    end
  end
end
