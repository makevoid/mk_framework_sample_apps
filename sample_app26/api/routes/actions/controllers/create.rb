# frozen_string_literal: true

module SampleApp26
  class ActionsCreateController < MK::Controller
    route do |r|
      SessionFlow.perform(r)
    end
  end
end
