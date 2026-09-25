# frozen_string_literal: true

module SampleApp22
  class DeskIndexController < MK::Controller
    route do |r|
      Desk.overview(r)
    end
  end
end
