# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp17
  # Participants operations for ledger.
  module Ledger
    def self.participant(request)
      input = request.input.permit(group_id: Integer, name: String)
      DB.transaction(mode: :immediate) do
        parent = group(request, parent_key(request, input))
        ds = DB[:participants].where(group_id: parent[:id])
        raise MK::Conflict, 'A group supports up to 30 people' if ds.count >= 30

        name = text(input[:name], 1, 60)
        raise MK::Conflict, 'That name is already in this group' if ds.all.any? { |p| p[:name].downcase == name.downcase }

        key = ds.insert(group_id: parent[:id], name: name)
        { participant: DB[:participants][id: key] }
      end
    end

    def self.delete_participant(request)
      DB.transaction(mode: :immediate) do
        row = DB[:participants][id: id(request)] or raise MK::NotFound
        parent = group(request, row[:group_id])
        raise MK::Conflict, 'Keep at least two participants' if DB[:participants].where(group_id: parent[:id]).count <= 2
        raise MK::Conflict, 'This participant has transaction history' if participant_history?(row[:id])

        DB[:participants].where(id: row[:id]).delete
        { deleted: true }
      end
    end

    def self.participant_history?(person_id)
      DB[:expenses].where(payer_id: person_id).any? || DB[:shares].where(participant_id: person_id).any? ||
        DB[:reimbursements].where(Sequel.|({ from_id: person_id }, { to_id: person_id })).any?
    end
  end
end
