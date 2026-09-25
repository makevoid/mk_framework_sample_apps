# frozen_string_literal: true

module SampleApp10
  # Queries and edits journal entries and their publishing metadata.
  module Publishing
    FIELDS = { title: String, slug: String, summary: String, body: String, kind: String, status: String, cover: String,
               featured: :boolean, series: String, source_url: String, demo_url: String, tags: Array, related_ids: Array, images: Array }.freeze
    DEFAULTS = { kind: 'article', status: 'draft', summary: '', body: '', cover: '', featured: false, series: '', source_url: '', demo_url: '' }.freeze

    def self.save(request, id: nil)
      input = request.input.permit(**FIELDS)
      relations = extract_relations(input)
      DB.transaction(mode: :immediate) { save_entry(input, id, relations) }
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new('Please check the entry', details: err.model.errors)
    rescue Sequel::UniqueConstraintViolation
      raise MK::Conflict, 'This slug is already in use'
    end

    def self.extract_relations(input)
      tags = normalize_tags(input.delete(:tags))
      links = input.delete(:related_ids)
      images = input.delete(:images)
      validate_relation_links!(links)
      raise MK::BadRequest, 'Use up to 12 local images with captions' if images && !(images.length <= 12 && images.all? { |image| valid_image?(image) })

      { tags: tags, links: links, images: images }
    end

    def self.normalize_tags(tags)
      return unless tags
      raise MK::BadRequest, 'Use up to 12 tags of 1–32 characters' unless tags.length <= 12 && tags.all? { |tag| tag.is_a?(String) && (1..32).cover?(tag.strip.length) }

      tags.map { |tag| tag.strip.downcase }.uniq
    end

    def self.valid_image?(image)
      image.is_a?(Hash) && %r{\A(?:[a-z0-9-]+|/uploads/[a-f0-9]{32})\z}.match?(image['url'].to_s) &&
        image['caption'].is_a?(String) && image['caption'].length <= 160
    end

    def self.save_entry(input, record_id, relations)
      entry = record_id ? (Entry[record_id] or raise MK::NotFound) : Entry.new(DEFAULTS)
      assign_entry_slug!(input) unless record_id
      entry.set(input)
      entry.published_at = Time.now.utc if entry.status == 'published' && !entry.published_at
      validate_links!(entry, relations[:links])
      entry.save
      replace_relations(entry, relations)
      { entry: serialize(entry, admin: true) }
    end

    def self.validate_links!(entry, links)
      return unless links
      raise MK::BadRequest, 'Related entry does not exist' if Entry.where(id: links.uniq).count != links.uniq.length
      raise MK::BadRequest, 'An entry cannot link to itself' if entry.id && links.include?(entry.id)
    end

    def self.replace_tags(entry, tags)
      DB[:entry_tags].where(entry_id: entry.id).delete
      tags.each do |name|
        tag_id = DB[:tags].where(name: name).get(:id) || DB[:tags].insert(name: name)
        DB[:entry_tags].insert(entry_id: entry.id, tag_id: tag_id)
      end
    end

    def self.replace_links(entry, links)
      DB[:entry_links].where(entry_id: entry.id).delete
      links.uniq.each { |related_id| DB[:entry_links].insert(entry_id: entry.id, related_id: related_id) }
    end

    def self.replace_images(entry, images)
      DB[:entry_images].where(entry_id: entry.id).delete
      images.each_with_index { |image, index| DB[:entry_images].insert(entry_id: entry.id, url: image['url'], caption: image['caption'], position: index) }
    end

    def self.validate_relation_links!(links)
      return unless links
      return if links.length <= 20 && links.all? { |link| link.is_a?(Integer) }

      raise MK::BadRequest, 'Select up to 20 related entries'
    end

    def self.assign_entry_slug!(input)
      return unless input.fetch(:slug, '').empty?

      input[:slug] = input.fetch(:title, '').downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-|-\z/, '')
    end

    def self.replace_relations(entry, relations)
      replace_tags(entry, relations[:tags]) if relations[:tags]
      replace_links(entry, relations[:links]) if relations[:links]
      replace_images(entry, relations[:images]) if relations[:images]
    end
  end
end

require_relative 'publishing/queries'
