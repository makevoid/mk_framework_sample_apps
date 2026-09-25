# frozen_string_literal: true

module SampleApp33
  class EnergyDeskIndexController < MK::Controller
    route do |r|
      Desk.read(r)
    end
  end
end
