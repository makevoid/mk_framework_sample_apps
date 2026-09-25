# frozen_string_literal: true

module SampleApp28
  class ObservatoryIndexController < MK::Controller
    route do |r|
      Observatory.load(r)
    end
  end
end
