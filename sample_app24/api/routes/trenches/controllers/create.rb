# frozen_string_literal: true

module SampleApp24
  class TrenchesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :trenches)
    end
  end
end
