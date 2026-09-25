# frozen_string_literal: true

module SampleApp2
  class TodosCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        completed: :boolean,
        weekly_goal: Integer,
        cue: String
      )
      Todo.new(attributes)
    end
  end
end
