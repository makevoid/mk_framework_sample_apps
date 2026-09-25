# frozen_string_literal: true

module SampleApp17
  # Handles expenses requests for the update action.
  class ExpensesUpdateController < MK::Controller
    route do |r|
      Ledger.write_expense(r)
    end
  end
end
