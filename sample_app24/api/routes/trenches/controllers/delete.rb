# frozen_string_literal: true

module SampleApp24
  class TrenchesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :trenches)
    end
  end
end
