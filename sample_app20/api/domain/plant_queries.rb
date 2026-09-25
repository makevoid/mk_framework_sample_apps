# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp20
  # Plant queries operations for domain.
  module Domain
    module_function

    def catalog_index(request) = { light: LIGHT, kinds: KINDS, images: %w[monstera fern rubber] }

    def decorate(row)
      last_water = DB[:care_logs].where(plant_id: row[:id], kind: 'water').max(:date)
      last_feed = DB[:care_logs].where(plant_id: row[:id], kind: 'feed').max(:date)
      last_water = date(last_water) if last_water
      last_feed = date(last_feed) if last_feed
      water_due = (last_water || row[:acquired_on]) + row[:water_every]
      feed_due = (last_feed || row[:acquired_on]) + row[:feed_every]
      row.merge(last_water: last_water, last_feed: last_feed, water_due: water_due, feed_due: feed_due, needs_water: water_due <= Date.today, needs_feed: feed_due <= Date.today,
                growth_count: DB[:growth_entries].where(plant_id: row[:id]).count)
    end

    def plants_index(request)
      user = Auth.require_user!(request)
      input = data(request, q: String, location: String, status: String)
      all = DB[:plants].where(user_id: user[:id])
      rows = filtered_plants(all, input).order(:id).all.map { |row| decorate(row) }
      rows.select! { |row| row[:needs_water] || row[:needs_feed] } if input[:status] == 'due'
      limit, offset = paging(request)
      { plants: rows.slice(offset, limit) || [], total: rows.length, locations: all.select_map(:location).uniq.sort, stats: plant_stats(all) }
    end

    def filtered_plants(all, input)
      dataset = all.where(archived: input[:status] == 'archived')
      unless input[:q].to_s.empty?
        pattern = "%#{dataset.escape_like(input[:q])}%"
        dataset = dataset.where(Sequel.|(Sequel.ilike(:name, pattern), Sequel.ilike(:species, pattern)))
      end
      dataset = dataset.where(location: input[:location]) unless input[:location].to_s.empty?
      dataset
    end

    def plant_stats(all)
      active = all.where(archived: false).all.map { |row| decorate(row) }
      { total: active.length, water: active.count { |plant| plant[:needs_water] }, feed: active.count { |plant| plant[:needs_feed] },
        logs: DB[:care_logs].where(plant_id: all.select(:id)).count }
    end

    def plants_show(request)
      row = owned(request, :plants)
      { plant: decorate(row), care_logs: DB[:care_logs].where(plant_id: row[:id]).reverse_order(:date, :id).all,
        growth_entries: DB[:growth_entries].where(plant_id: row[:id]).reverse_order(:date, :id).all }
    end
  end
end
