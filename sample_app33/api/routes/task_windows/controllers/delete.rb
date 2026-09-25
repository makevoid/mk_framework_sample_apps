# frozen_string_literal: true

module SampleApp33
  class TaskWindowsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :task_windows)
    end
  end
end
