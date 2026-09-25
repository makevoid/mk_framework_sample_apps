# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp14
  # Maintenance operations for booking.
  module Booking
    def self.blocks(request)
      Auth.require_user!(request, 'admin')
      { blocks: DB[:blocks].where { ends_at > Time.now.utc }.order(:starts_at).all.map { |x| x.merge(resource_name: DB[:resources][id: x[:resource_id]][:name]) } }
    end

    def self.block(request)
      Auth.require_user!(request, 'admin')
      input = request.input.permit(resource_id: Integer, date: String, start_time: String, end_time: String, reason: String)
      _, _, first, last = interval(input)
      reason = input.fetch(:reason, '').strip
      raise MK::ValidationError, 'Enter a maintenance reason (2–200 characters)' unless (2..200).cover?(reason.length)

      row = DB.transaction(mode: :immediate) do
        resource_record(input[:resource_id], include_inactive: true)
        check_free!(input[:resource_id], first, last)
        key = DB[:blocks].insert(resource_id: input[:resource_id], starts_at: first, ends_at: last, reason: reason)
        DB[:blocks][id: key]
      end
      { block: row }
    end

    def self.unblock(request)
      Auth.require_user!(request, 'admin')
      row = DB[:blocks][id: id(request)] or raise MK::NotFound
      DB[:blocks].where(id: row[:id]).delete
      { block: row }
    end
  end
end
