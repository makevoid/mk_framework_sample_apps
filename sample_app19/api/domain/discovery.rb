# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp19
  # Discovery operations for domain.
  module Domain
    module_function

    def catalog_index(request) = { provider: 'NASA Astronomy Picture of the Day', configured_key: !ENV.fetch('NASA_API_KEY', '').empty?, max_range_days: 7 }

    def entries_index(request)
      input = data(request, q: String)
      ds = DB[:entries]
      ds = ds.where(Sequel.ilike(:title, "%#{ds.escape_like(input[:q])}%")) unless input[:q].to_s.empty?
      { entries: ds.reverse_order(:date).limit(*paging(request)).all, total: ds.count }
    end

    def entries_show(request) = { entry: DB[:entries][id: id(request)] || (raise MK::NotFound) }

    def discovery_index(request)
      first, last = discovery_dates(data(request, date: String, start_date: String, end_date: String))
      ds = DB[:entries].where(date: first..last)
      return { entries: ds.reverse_order(:date).all, source: 'cache', warning: '' } if ds.count == (last - first).to_i + 1

      fetch_discovery(ds, first, last)
    end

    def discovery_dates(input)
      validate_date_selection!(input)

      first = date(input[:date] || input[:start_date] || Date.today.to_s)
      last = date(input[:date] || input[:end_date] || first.to_s)
      validate_discovery_dates!(first, last)
      [first, last]
    end

    def validate_discovery_dates!(first, last)
      return if first >= Date.new(1995, 6, 16) && last <= Date.today && (0..6).cover?((last - first).to_i)

      raise MK::BadRequest, 'Choose up to seven days between 16 June 1995 and today'
    end

    def fetch_discovery(dataset, first, last)
      rows = NASA.fetch(first, last)
      DB.transaction do
        rows.each { |row| DB[:entries].insert_conflict(target: :date, update: row.reject { |key, _| key == :date }).insert(row) }
      end
      { entries: dataset.reverse_order(:date).all, source: 'NASA', warning: rows.empty? ? 'NASA has no entries for these dates yet.' : '' }
    rescue NASA::Unavailable => err
      { entries: dataset.reverse_order(:date).all, source: 'cache', warning: err.message }
    end

    def validate_date_selection!(input)
      raise MK::BadRequest, 'Choose one date or a date range' if input[:date] && (input[:start_date] || input[:end_date])
    end
  end
end
