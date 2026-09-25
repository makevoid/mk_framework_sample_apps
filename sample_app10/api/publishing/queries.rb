# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp10
  # Queries operations for publishing.
  module Publishing
    def self.list(request, admin: false)
      page = request.page
      input = request.input.permit(kind: String, q: String, tag: String, series: String, status: String)
      scope = filtered_scope(input, admin)
      entries = scope.order(Sequel.desc(:featured), Sequel.desc(:published_at), Sequel.desc(:id)).limit(page[:limit], page[:offset])
      { entries: entries.all.map { |item| serialize(item, full: false) }, total: scope.count, limit: page[:limit], offset: page[:offset] }
    end

    def self.filtered_scope(input, admin)
      scope = admin ? Entry.dataset : Entry.where(status: 'published')
      fields = admin ? [:kind, :series, :status] : [:kind, :series]
      fields.each { |key| scope = scope.where(key => input[key]) if input[key] && !input[key].empty? }
      scope = search_scope(scope, input[:q])
      return scope if input[:tag].to_s.empty?

      tags = DB[:tags].where(name: input[:tag]).select(:id)
      scope.where(id: DB[:entry_tags].where(tag_id: tags).select(:entry_id))
    end

    def self.search_scope(scope, query)
      return scope if query.to_s.empty?
      raise MK::BadRequest, 'Search is too long' if query.length > 120

      pattern = "%#{scope.escape_like(query)}%"
      scope.where(Sequel.ilike(:title, pattern) | Sequel.ilike(:summary, pattern) | Sequel.ilike(:body, pattern))
    end

    def self.serialize(entry, full: true, admin: false)
      value = entry.values.merge(metadata(entry))
      if full
        value[:related] = related_entries(entry, admin)
        value[:related_ids] = value[:related].map { |item| item[:id] }
      else
        value.delete(:body)
      end
      value
    end

    def self.metadata(entry)
      tag_ids = DB[:entry_tags].where(entry_id: entry.id).select(:tag_id)
      { reading_minutes: [1, (entry.body.split.length / 200.0).ceil].max, tags: DB[:tags].where(id: tag_ids).order(:name).select_map(:name),
        images: DB[:entry_images].where(entry_id: entry.id).order(:position).all }
    end

    def self.related_entries(entry, admin)
      links = Entry.where(id: DB[:entry_links].where(entry_id: entry.id).select(:related_id))
      links = links.where(status: 'published') unless admin
      links.order(:title).all.map { |item| item.values.slice(:id, :title, :slug, :kind, :cover, :summary) }
    end
  end
end
