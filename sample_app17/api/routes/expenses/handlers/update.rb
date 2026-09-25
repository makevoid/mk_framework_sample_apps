# frozen_string_literal: true

module SampleApp17
  # Formats update responses for expenses.
  class ExpensesUpdateHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
