# frozen_string_literal: true

module SampleApp1
  class TodosUpdateController < MK::Controller
    route do |r|
      record = Todo[r.path_params.fetch(:id)] or raise MK::NotFound, 'Todo not found'
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        completed: :boolean,
        scheduled_on: String,
        daypart: String,
        minutes: Integer
      )
      record.set(attributes)
    end
  end
end
