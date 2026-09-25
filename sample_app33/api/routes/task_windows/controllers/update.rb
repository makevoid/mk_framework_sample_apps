# frozen_string_literal: true

module SampleApp33
  class TaskWindowsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :task_windows)
    end
  end
end
