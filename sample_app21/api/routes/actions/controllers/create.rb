# frozen_string_literal: true

module SampleApp21
  class ActionsCreateController < MK::Controller
    route do |r|
      Workflow.perform(r)
    end
  end
end
