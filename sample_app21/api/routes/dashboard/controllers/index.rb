# frozen_string_literal: true

module SampleApp21
  class DashboardIndexController < MK::Controller
    route do |r|
      Workflow.dashboard
    end
  end
end
