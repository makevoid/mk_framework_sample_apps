# frozen_string_literal: true

module SampleApp23
  class FixturesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :fixtures)
    end
  end
end
