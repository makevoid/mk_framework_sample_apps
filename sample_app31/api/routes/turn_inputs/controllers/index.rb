# frozen_string_literal: true

module SampleApp31
  class TurnInputsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :turn_inputs)
    end
  end
end
