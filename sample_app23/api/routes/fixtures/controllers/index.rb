# frozen_string_literal: true

module SampleApp23
  class FixturesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :fixtures)
    end
  end
end
