# frozen_string_literal: true

module SampleApp22
  class PitchesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :pitches)
    end
  end
end
