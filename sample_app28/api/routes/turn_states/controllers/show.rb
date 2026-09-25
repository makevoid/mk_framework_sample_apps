# frozen_string_literal: true

module SampleApp28
  class TurnStatesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :turn_states)
    end
  end
end
