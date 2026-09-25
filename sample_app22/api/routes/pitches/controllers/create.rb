# frozen_string_literal: true

module SampleApp22
  class PitchesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :pitches)
    end
  end
end
