# frozen_string_literal: true

module SampleApp3
  class TodosUpdateController < MK::Controller
    route do |r|
      record = Todo[r.path_params.fetch(:id)] or raise MK::NotFound, 'Todo not found'
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        completed: :boolean,
        impact: Integer,
        effort: Integer,
        confidence: Integer,
        hypothesis: String
      )
      record.set(attributes)
    end
  end
end
