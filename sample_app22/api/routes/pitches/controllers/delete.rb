# frozen_string_literal: true

module SampleApp22
  class PitchesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :pitches)
    end
  end
end
