# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp20
  # Care operations for domain.
  module Domain
    module_function

    def care_logs_create(request)
      input = data(request, plant_id: Integer, kind: String, date: String, notes: String)
      DB.transaction(mode: :immediate) do
        row = owned(request, :plants, input[:plant_id])
        raise MK::Conflict, 'Restore the plant before recording care' if row[:archived]
        raise MK::ValidationError, 'Choose a care action' unless KINDS.include?(input[:kind])

        day = date(input[:date])
        raise MK::ValidationError, 'Care date must be between acquisition and today' unless (row[:acquired_on]..Date.today).cover?(day)

        key = DB[:care_logs].insert(plant_id: row[:id], kind: input[:kind], date: day, notes: input.fetch(:notes, '')[0, 2000])
        { care_log: DB[:care_logs][id: key], plant: decorate(row) }
      end
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'This care action is already recorded for that day'
    end

    def care_logs_delete(request)
      row = DB[:care_logs][id: id(request)] or raise MK::NotFound
      owned(request, :plants, row[:plant_id])
      DB[:care_logs].where(id: row[:id]).delete
      { deleted: true }
    end
  end
end
