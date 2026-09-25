# frozen_string_literal: true

module SampleApp22
  class CorrectionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :corrections)
    end
  end
end
