# frozen_string_literal: true

module SampleApp1
  class TodosCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        completed: :boolean,
        scheduled_on: String,
        daypart: String,
        minutes: Integer
      )
      Todo.new(attributes)
    end
  end
end
