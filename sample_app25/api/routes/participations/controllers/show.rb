# frozen_string_literal: true

module SampleApp25
  class ParticipationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :participations)
    end
  end
end
