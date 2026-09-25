# frozen_string_literal: true

module SampleApp25
  class ParticipationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :participations)
    end
  end
end
