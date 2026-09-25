# frozen_string_literal: true

module SampleApp28
  class TurnStatesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :turn_states)
    end
  end
end
