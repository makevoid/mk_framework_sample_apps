# frozen_string_literal: true

module SampleApp17
  # Handles reimbursements requests for the create action.
  class ReimbursementsCreateController < MK::Controller
    route do |r|
      Ledger.reimburse(r)
    end
  end
end
