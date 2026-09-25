# frozen_string_literal: true

module SampleApp24
  class TrenchesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :trenches)
    end
  end
end
