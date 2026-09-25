# frozen_string_literal: true

module SampleApp26
  class WorkbenchIndexController < MK::Controller
    route do |r|
      Workbench.load(r)
    end
  end
end
