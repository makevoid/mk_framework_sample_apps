# frozen_string_literal: true

module SampleApp17
  # Handles expenses requests for the delete action.
  class ExpensesDeleteController < MK::Controller
    route do |r|
      Ledger.delete_expense(r)
    end
  end
end
