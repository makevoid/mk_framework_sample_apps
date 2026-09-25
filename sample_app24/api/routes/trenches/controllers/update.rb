# frozen_string_literal: true

module SampleApp24
  class TrenchesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :trenches)
    end
  end
end
