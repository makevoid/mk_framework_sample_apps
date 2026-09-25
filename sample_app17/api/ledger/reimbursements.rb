# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp17
  # Reimbursements operations for ledger.
  module Ledger
    def self.reimburse(request)
      input = request.input.permit(group_id: Integer, from_id: Integer, to_id: Integer, amount_cents: Integer, date: String, note: String)
      DB.transaction(mode: :immediate) do
        parent = group(request, parent_key(request, input))
        person(input[:from_id], parent)
        person(input[:to_id], parent)
        raise MK::ValidationError, 'Choose two different participants' if input[:from_id] == input[:to_id]

        key = DB[:reimbursements].insert(group_id: parent[:id], from_id: input[:from_id], to_id: input[:to_id], amount_cents: cents(input[:amount_cents]), date: date(input[:date]),
                                         note: text(input.fetch(:note, ''), 0, 200))
        { reimbursement: DB[:reimbursements][id: key] }
      end
    end

    def self.delete_reimbursement(request)
      DB.transaction(mode: :immediate) do
        row = DB[:reimbursements][id: id(request)] or raise MK::NotFound
        group(request, row[:group_id])
        DB[:reimbursements].where(id: row[:id]).delete
        { deleted: true }
      end
    end
  end
end
