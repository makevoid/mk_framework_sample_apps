# frozen_string_literal: true

module SampleApp25
  module Catalog
    SCHEMAS = {
      research_trees: { name: String, description: String },
      people: { tree_id: Integer, display_name: String, biography: String, portrait: String,
                birth_earliest: [Integer, NilClass], birth_latest: [Integer, NilClass],
                death_earliest: [Integer, NilClass], death_latest: [Integer, NilClass] },
      events: { tree_id: Integer, title: String, kind: String, place: String, notes: String,
                earliest: [Integer, NilClass], latest: [Integer, NilClass] },
      sources: { tree_id: Integer, title: String, reference: String, kind: String, notes: String, asset_key: String },
      excerpts: { source_id: Integer, locator: String, text: String }
    }.freeze
    PORTRAITS = ['elin-portrait', 'tomas-portrait', 'mira-portrait', 'jonas-portrait'].freeze
    PLATES = ['archive-table', 'river-village'].freeze
  end
end
