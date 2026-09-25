# frozen_string_literal: true

module SampleApp33
  class TaskWindowsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :task_windows)
    end
  end
end
