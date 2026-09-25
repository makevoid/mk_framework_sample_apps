# frozen_string_literal: true

module SampleApp24
  class TrenchesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :trenches)
    end
  end
end
