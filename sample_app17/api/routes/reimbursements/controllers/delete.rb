# frozen_string_literal: true

module SampleApp17
  # Handles reimbursements requests for the delete action.
  class ReimbursementsDeleteController < MK::Controller
    route do |r|
      Ledger.delete_reimbursement(r)
    end
  end
end
