# frozen_string_literal: true

module SampleApp23
  class MatchdayIndexController < MK::Controller
    route do |r|
      Matchday.index(r)
    end
  end
end
