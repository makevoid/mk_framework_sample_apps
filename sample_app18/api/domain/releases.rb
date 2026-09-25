# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp18
  # Releases operations for domain.
  module Domain
    module_function

    def merges_create(request)
      user = admin(request)
      input = data(request, source_id: Integer, target_id: Integer)
      raise MK::ValidationError, 'Choose two different requests' if input[:source_id] == input[:target_id]

      DB.transaction(mode: :immediate) do
        source = request_row(request, input[:source_id])
        target = request_row(request, input[:target_id])
        raise MK::Conflict, 'Choose an active destination and an unmerged source' if source[:status] == 'merged' || %w[pending declined merged].include?(target[:status])

        transfer_discussion(source, target)
        record_merge(source, target, user)
        { request: decorate(DB[:requests][id: target[:id]], request) }
      end
    end

    def transfer_discussion(source, target)
      DB[:votes].where(request_id: source[:id]).all.each do |vote|
        DB[:votes].insert_conflict(target: [:request_id, :user_id]).insert(request_id: target[:id], user_id: vote[:user_id])
      end
      DB[:votes].where(request_id: source[:id]).delete
      DB[:comments].where(request_id: source[:id]).update(request_id: target[:id])
    end

    def releases_index(request)
      ds = admin?(request) ? DB[:releases] : DB[:releases].where(published: true)
      { releases: ds.reverse_order(:date, :id).all }
    end

    def releases_show(request)
      row = (admin?(request) ? DB[:releases] : DB[:releases].where(published: true))[id: id(request)] or raise MK::NotFound
      { release: row, requests: public_requests.where(release_id: row[:id], status: 'shipped').all.map { |x| decorate(x, request) } }
    end

    def releases_create(request) = write_release(request, true)

    def releases_update(request) = write_release(request, false)

    def write_release(request, create)
      admin(request)
      input = data(request, title: String, body: String, date: String, published: [TrueClass, FalseClass], version: Integer)
      DB.transaction(mode: :immediate) do
        row = create ? {} : (DB[:releases][id: id(request)] or raise MK::NotFound)
        version!(row, input) unless create
        values = row.merge(input)
        attrs = { title: text(values[:title], 'Release title', 140), body: text(values[:body], 'Release notes'), date: date(values[:date]),
                  published: values.fetch(:published, false), version: create ? 1 : row[:version] + 1 }
        key = create ? DB[:releases].insert(attrs) : row[:id]
        DB[:releases].where(id: key).update(attrs) unless create
        { release: DB[:releases][id: key] }
      end
    end

    def releases_delete(request)
      admin(request)
      DB[:releases][id: id(request)] or raise MK::NotFound
      DB[:releases].where(id: id(request)).delete
      { deleted: true }
    end

    def record_merge(source, target, user)
      record_history(source, 'merged', user, "Merged into ##{target[:id]}")
      record_history(target, target[:status], user, "Merged ##{source[:id]}; comments and unique votes preserved")
      DB[:requests].where(id: source[:id]).update(status: 'merged', merged_into: target[:id], release_id: nil, version: source[:version] + 1)
      DB[:requests].where(id: target[:id]).update(version: target[:version] + 1)
    end
  end
end
