# frozen_string_literal: true

module SampleApp33
  class TaskStatesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :task_states)
    end
  end
end
