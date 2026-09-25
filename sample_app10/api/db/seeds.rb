# frozen_string_literal: true

require_relative '../app'
module SampleApp10
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    ENTRIES = [
      ['article', 'Software that leaves room to think', 'software-that-leaves-room-to-think',
       'On smaller tools, deliberate interfaces, and making the important things feel obvious.', 'hero', %w[design architecture], 'Notes on craft'],
      ['article', 'A small API, built with intention', 'a-small-api', 'Controllers, boundaries, and the quiet power of returning exactly what the interface needs.',
       'project-orbit', %w[ruby api], 'Building in public'],
      ['article', 'The case for a simpler frontend', 'a-simpler-frontend', 'A field guide to components, predictable state, and the value of understanding your tools.',
       'project-grid', %w[javascript design], 'Building in public'],
      ['article', 'What a database transaction protects', 'database-transactions', 'Looking closely at the moment several changes need to become one promise.', 'footer',
       %w[ruby databases], 'Notes on craft'],
      ['project', 'Orbit — a tiny observability console', 'orbit', 'A focused interface for understanding application health without losing the larger picture.',
       'project-orbit', %w[ruby javascript sqlite], ''],
      ['project', 'Gridkit — a workspace for good ideas', 'gridkit', 'A modular planning workspace exploring the relationship between structure and creative freedom.',
       'project-grid', %w[design javascript], '']
    ].freeze

    def self.run
      return unless Entry.count.zero?

      DB.transaction do
        entries = seed_published
        DB[:entry_links].insert(entry_id: entries[4].id, related_id: entries[1].id)
        DB[:entry_links].insert(entry_id: entries[1].id, related_id: entries[4].id)
        seed_draft
      end
      puts 'Buildlog: seeded six published entries and one private draft.'
    end

    def self.seed_published
      data = ENTRIES
      data.map.with_index { |record, index| seed_entry(record, index) }
    end

    def self.seed_draft
      Entry.create(title: 'A note for tomorrow', slug: 'a-note-for-tomorrow', summary: 'An unpublished idea waiting for its next edit.',
                   body: '## Work in progress\n\nOnly the editor can see this draft.', kind: 'article', status: 'draft', cover: 'hero', featured: false, series: '',
                   source_url: '', demo_url: '')
    end

    def self.seed_entry(record, index)
      kind, title, slug, summary, cover, tags, series = record
      body = "## The idea\n\n#{summary}\n\nGood software starts with a clear question. What does someone need to understand, and what can we leave " \
        "out? This is a fictional demonstration of a developer journal and portfolio.\n\n## Implementation " \
        "notes\n\nKeep the data boundary explicit. Let the interface express the work in small, understandable " \
        "steps.\n\n```ruby\nclass Journal\n  def published\n    Entry.where(status: 'published')\n  " \
        "end\nend\n```\n\n## What I learned\n\n- Start with the smallest complete workflow.\n- Make failure states as " \
        "considered as the happy path.\n- Keep the original intent close to the code.\n\nThe next iteration will " \
        "explore better ways to connect related ideas."
      entry = Entry.create(title: title, slug: slug, summary: summary, body: body, kind: kind, status: 'published', cover: cover, featured: index.zero?, series: series,
                           source_url: '', demo_url: '', published_at: Time.now.utc - index * 86_400)
      seed_tags(entry, tags)
      DB[:entry_images].insert(entry_id: entry.id, url: cover, caption: 'Concept study · illustrative project artwork', position: 0) if kind == 'project'
      entry
    end

    def self.seed_tags(entry, tags)
      tags.each do |name|
        tag_id = DB[:tags].where(name: name).get(:id) || DB[:tags].insert(name: name)
        DB[:entry_tags].insert(entry_id: entry.id, tag_id: tag_id)
      end
    end
  end
end
