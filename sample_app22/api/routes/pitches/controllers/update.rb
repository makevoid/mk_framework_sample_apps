# frozen_string_literal: true

module SampleApp22
  class PitchesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :pitches)
    end
  end
end
