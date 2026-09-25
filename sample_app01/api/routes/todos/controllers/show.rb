# frozen_string_literal: true

module SampleApp1
  class TodosShowController < MK::Controller
    route do |r|
      Todo[r.path_params.fetch(:id)] or raise MK::NotFound, 'Todo not found'
    end
  end
end
