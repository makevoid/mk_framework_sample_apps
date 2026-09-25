# frozen_string_literal: true

module SampleApp23
  class BracketSlotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :bracket_slots)
    end
  end
end
