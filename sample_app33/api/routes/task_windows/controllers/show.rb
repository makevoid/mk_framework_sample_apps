# frozen_string_literal: true

module SampleApp33
  class TaskWindowsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :task_windows)
    end
  end
end
