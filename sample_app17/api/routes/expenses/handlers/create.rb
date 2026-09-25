# frozen_string_literal: true

module SampleApp17
  # Formats create responses for expenses.
  class ExpensesCreateHandler < MK::Handler
    handler do |r|
      r.response.status = 201
      Output.json(model)
    end
  end
end
