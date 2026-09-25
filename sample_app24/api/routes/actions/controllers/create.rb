# frozen_string_literal: true

module SampleApp24
  class ActionsCreateController < MK::Controller
    route do |r|
      Workflow.perform(r)
    end
  end
end
