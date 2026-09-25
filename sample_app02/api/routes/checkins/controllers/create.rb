# frozen_string_literal: true

module SampleApp2
  class CheckinsCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(todo_id: Integer, day: String)
      todo = Todo[attributes[:todo_id]] or raise MK::NotFound, 'Ritual not found'
      raise MK::ValidationError, 'Restore this ritual before checking in' if todo.completed

      Checkin.new(attributes)
    end
  end
end
