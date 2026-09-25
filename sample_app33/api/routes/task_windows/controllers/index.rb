# frozen_string_literal: true

module SampleApp33
  class TaskWindowsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :task_windows)
    end
  end
end
