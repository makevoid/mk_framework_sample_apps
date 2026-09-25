# frozen_string_literal: true

module SampleApp17
  # Handles expenses requests for the create action.
  class ExpensesCreateController < MK::Controller
    route do |r|
      Ledger.write_expense(r, create: true)
    end
  end
end
