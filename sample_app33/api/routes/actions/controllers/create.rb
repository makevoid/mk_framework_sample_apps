# frozen_string_literal: true

module SampleApp33
  class ActionsCreateController < MK::Controller
    route do |r|
      RunFlow.perform(r)
    end
  end
end
