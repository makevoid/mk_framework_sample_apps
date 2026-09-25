# frozen_string_literal: true

module SampleApp31
  class TurnInputsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :turn_inputs)
    end
  end
end
