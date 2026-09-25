# frozen_string_literal: true

module SampleApp31
  class WaterDeskIndexController < MK::Controller
    route do |r|
      Desk.read(r)
    end
  end
end
