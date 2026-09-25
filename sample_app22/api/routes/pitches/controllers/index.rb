# frozen_string_literal: true

module SampleApp22
  class PitchesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :pitches)
    end
  end
end
