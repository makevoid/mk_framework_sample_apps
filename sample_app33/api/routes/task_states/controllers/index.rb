# frozen_string_literal: true

module SampleApp33
  class TaskStatesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :task_states)
    end
  end
end
