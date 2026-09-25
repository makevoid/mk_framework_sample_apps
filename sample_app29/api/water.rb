# frozen_string_literal: true

module SampleApp29
  module Water
    def self.balance(reservation)
      entries = DB[:usage_entries].where(reservation_id: reservation[:id]).all
      used = entries.select { |entry| entry[:kind] == 'used' }.sum { |entry| entry[:liters] }
      released = entries.select { |entry| entry[:kind] == 'released' }.sum { |entry| entry[:liters] }
      { used: used, released: released, held: reservation[:liters] - used - released }
    end

    def self.summary(quota)
      reservations = DB[:water_reservations].where(quota_id: quota[:id]).order(:id).all.map { |reservation| reservation.merge(balance(reservation)) }
      used = reservations.sum { |row| row[:used] }
      held = reservations.sum { |row| row[:held] }
      { quota: quota, reservations: reservations, used: used, held: held, released: reservations.sum { |row| row[:released] },
        committed: used + held, available: quota[:budget_liters] - used - held }
    end

    def self.quota!(data, old)
      Catalog.integer!(data[:week], 1, 52, 'Simulation week')
      Catalog.integer!(data[:budget_liters], 1, 1_000_000, 'Shared weekly liters')
      return unless old && data[:budget_liters] < summary(old)[:committed]

      raise MK::Conflict, 'The weekly budget cannot be smaller than water already used or held.'
    end

    def self.perform(action, input)
      Catalog.integer!(input[:liters], 1, 1_000_000, 'Liters')
      action == 'reserve' ? reserve(input) : record(action, input)
    end

    def self.reserve(input)
      quota = Catalog.find(:water_quotas, input[:id])
      Catalog.version!(quota, input)
      eligible_assignment!(quota, input[:assignment_id])
      raise MK::Conflict, "Only #{summary(quota)[:available]} liters remain in this week’s shared budget." if input[:liters] > summary(quota)[:available]

      reservation = WaterReservation.create(quota_id: quota[:id], assignment_id: input[:assignment_id], liters: input[:liters], notes: input[:notes]).values
      WaterQuota[quota[:id]].update(version: quota[:version] + 1)
      reservation
    end

    def self.eligible_assignment!(quota, assignment_id)
      snapshot = DB[:allocation_snapshots][season_id: quota[:season_id]] or raise MK::Conflict, 'Publish the season’s plots before reserving water.'
      eligible = JSON.parse(snapshot[:manifest])['plots'].any? { |plot| plot['assignment']['id'] == assignment_id }
      raise MK::BadRequest, 'Reserve water for a plot in this season’s published allocation.' unless eligible
    end

    def self.record(action, input)
      reservation = Catalog.find(:water_reservations, input[:id])
      Catalog.version!(reservation, input)
      available = balance(reservation)[:held]
      raise MK::Conflict, "Only #{available} unused reserved liters remain." if input[:liters] > available

      entry = UsageEntry.create(reservation_id: reservation[:id], kind: action == 'use' ? 'used' : 'released', liters: input[:liters], notes: input[:notes]).values
      WaterReservation[reservation[:id]].update(version: reservation[:version] + 1)
      quota = WaterQuota[reservation[:quota_id]]
      quota.update(version: quota.version + 1)
      entry
    end
  end
end
