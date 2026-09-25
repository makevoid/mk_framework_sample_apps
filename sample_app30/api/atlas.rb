# frozen_string_literal: true

module SampleApp30
  module Atlas
    def self.load(request)
      worlds = Catalog.rows(:worlds)
      world_id = request.input.integer(:world_id, default: worlds.first&.fetch(:id) || 0, min: 0)
      draft_id = request.input.integer(:draft_id, default: 0, min: 0)
      return { worlds: worlds, world: nil } if world_id.zero?

      Catalog.transaction { record(Catalog.find(:worlds, world_id), draft_id).merge(worlds: worlds) }
    end

    def self.record(world, draft_id)
      drafts = Catalog.rows(:atlas_drafts, world_id: world[:id])
      draft = draft_id.zero? ? drafts.last : drafts.find { |d| d[:id] == draft_id }
      raise MK::NotFound, 'Choose a draft in this world.' if !draft_id.zero? && !draft

      snapshots = Catalog.rows(:era_snapshots, world_id: world[:id])
      base = { world: world, drafts: drafts, draft: draft, snapshots: snapshots, cells: Catalog.rows(:hex_cells, world_id: world[:id]),
               factions: Catalog.rows(:factions, world_id: world[:id]) }
      return base unless draft

      base.merge(draft_record(draft, snapshots))
    end

    def self.draft_record(draft, snapshots)
      snapshot = snapshots.find { |s| s[:draft_id] == draft[:id] }
      map = snapshot ? JSON.parse(snapshot[:manifest], symbolize_names: true) : Eras.manifest(draft)
      review = snapshot ? { errors: [], pending: 0 } : Eras.review(draft)
      { map: map, review: review, snapshot: snapshot, ancestry: ancestry(draft[:base_snapshot_id], snapshots),
        comparable: comparable(draft, snapshots) }
    end

    def self.comparable(draft, snapshots)
      return [] unless draft[:base_snapshot_id]

      snapshots.select { |s| s[:parent_id] == draft[:base_snapshot_id] }
    end

    def self.ancestry(id, snapshots)
      ancestors = []
      while id
        record = snapshots.find { |s| s[:id] == id }
        break unless record

        ancestors.unshift(record)
        id = record[:parent_id]
      end
      ancestors
    end
  end
end
