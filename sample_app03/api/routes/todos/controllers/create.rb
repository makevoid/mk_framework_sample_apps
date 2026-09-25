# frozen_string_literal: true

module SampleApp3
  class TodosCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        completed: :boolean,
        impact: Integer,
        effort: Integer,
        confidence: Integer,
        hypothesis: String
      )
      Todo.new(attributes)
    end
  end
end
