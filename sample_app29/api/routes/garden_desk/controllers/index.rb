# frozen_string_literal: true

module SampleApp29
  class GardenDeskIndexController < MK::Controller
    route do |r|
      GardenDesk.load(r)
    end
  end
end
