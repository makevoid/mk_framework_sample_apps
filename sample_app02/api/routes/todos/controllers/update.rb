# frozen_string_literal: true

module SampleApp2
  class TodosUpdateController < MK::Controller
    route do |r|
      record = Todo[r.path_params.fetch(:id)] or raise MK::NotFound, 'Todo not found'
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        completed: :boolean,
        weekly_goal: Integer,
        cue: String
      )
      record.set(attributes)
    end
  end
end
