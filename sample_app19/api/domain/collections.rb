# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp19
  # Collections operations for domain.
  module Domain
    module_function

    def collections_index(request)
      user = Auth.require_user!(request)
      { collections: DB[:collections].where(user_id: user[:id]).order(:id).all.map { |c| c.merge(count: DB[:saved_entries].where(collection_id: c[:id]).count) } }
    end

    def collections_show(request)
      row = owned(request, :collections)
      { collection: row, saved_entries: DB[:saved_entries].where(collection_id: row[:id]).reverse_order(:id).all.map { |s| s.merge(entry: DB[:entries][id: s[:entry_id]]) } }
    end

    def collections_create(request) = write_collection(request, true)

    def collections_update(request) = write_collection(request, false)

    def write_collection(request, create)
      user = Auth.require_user!(request)
      input = data(request, name: String, description: String, version: Integer)
      DB.transaction(mode: :immediate) do
        row = create ? {} : owned(request, :collections)
        version!(row, input) unless create
        values = row.merge(input)
        attrs = { user_id: user[:id], name: text(values[:name], 'Collection name', 100), description: values.fetch(:description, '').to_s[0, 2000],
                  version: create ? 1 : row[:version] + 1 }
        key = create ? DB[:collections].insert(attrs) : row[:id]
        DB[:collections].where(id: key).update(attrs) unless create
        { collection: DB[:collections][id: key] }
      end
    end

    def collections_delete(request)
      row = owned(request, :collections)
      DB[:collections].where(id: row[:id]).delete
      { deleted: true }
    end

    def saved_entries_create(request)
      input = data(request, collection_id: Integer, entry_id: Integer, notes: String)
      owned(request, :collections, input[:collection_id])
      DB[:entries][id: input[:entry_id]] or raise MK::NotFound
      key = DB[:saved_entries].insert(collection_id: input[:collection_id], entry_id: input[:entry_id], notes: input.fetch(:notes, '')[0, 5000])
      { saved_entry: DB[:saved_entries][id: key] }
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'Already saved in this collection'
    end

    def saved_entries_update(request)
      input = data(request, notes: String, version: Integer)
      DB.transaction(mode: :immediate) do
        row = DB[:saved_entries][id: id(request)] or raise MK::NotFound
        owned(request, :collections, row[:collection_id])
        version!(row, input)
        DB[:saved_entries].where(id: row[:id]).update(notes: input.fetch(:notes, '')[0, 5000], version: row[:version] + 1)
        { saved_entry: DB[:saved_entries][id: row[:id]] }
      end
    end

    def saved_entries_delete(request)
      row = DB[:saved_entries][id: id(request)] or raise MK::NotFound
      owned(request, :collections, row[:collection_id])
      DB[:saved_entries].where(id: row[:id]).delete
      { deleted: true }
    end
  end
end
