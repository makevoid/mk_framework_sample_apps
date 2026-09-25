# frozen_string_literal: true

module SampleApp23
  class BracketSlotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :bracket_slots)
    end
  end
end
