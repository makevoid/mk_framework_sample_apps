# frozen_string_literal: true

module SampleApp30
  module Validation
    def self.enum!(value, allowed, label)
      raise MK::BadRequest, "Choose a registered #{label}." unless allowed.include?(value)
    end

    def self.guard(table, data, old = nil)
      immutable!(data, old) if old
      Catalog.draft!(data[:draft_id]) if data[:draft_id]
      configuration!(table, data, old)
      geography!(table, data, old)
    end

    def self.configuration!(table, data, old)
      case table
      when :worlds then world!(data, old)
      when :atlas_drafts then draft!(data, old)
      when :factions then faction!(data)
      when :historical_events then event!(data)
      when :change_proposals then Proposals.validate!(data)
      end
    end

    def self.geography!(table, data, old)
      case table
      when :settlements then settlement!(data)
      when :road_segments
        Geometry.edge!(data, land: true)
        data[:from_cell_id], data[:to_cell_id] = [data[:from_cell_id], data[:to_cell_id]].sort
      when :river_segments then Rivers.validate!(data, old)
      when :territory_drafts then Geometry.territory!(data, old)
      end
    end

    def self.immutable!(data, old)
      keys = [:world_id, :draft_id, :base_snapshot_id, :faction_id]
      raise MK::Conflict, 'This record keeps its original world, draft and faction.' if keys.any? { |key| old.key?(key) && old[key] != data[key] }
    end

    def self.world!(data, old)
      Catalog.integer!(data[:width], 2, 8, 'Width')
      Catalog.integer!(data[:height], 2, 8, 'Height')
      raise MK::Conflict, 'World dimensions stay fixed after creation.' if old && old.values_at(:width, :height) != data.values_at(:width, :height)
    end

    def self.draft!(data, old)
      Catalog.find(:worlds, data[:world_id])
      Catalog.draft!(old[:id]) if old
      Catalog.integer!(data[:year], 0, 9999, 'Fictional year')
      return unless data[:base_snapshot_id]

      parent = Catalog.find(:era_snapshots, data[:base_snapshot_id])
      raise MK::Conflict, 'A branch era must follow its exact parent year.' unless data[:year] > parent[:year]
    end

    def self.faction!(data)
      Catalog.find(:worlds, data[:world_id])
      enum!(data[:color], ['coral', 'teal', 'gold', 'violet'], 'faction color')
      enum!(data[:crest], ['sun', 'heron', 'moon', 'oak'], 'faction crest')
    end

    def self.settlement!(data)
      draft = Catalog.find(:atlas_drafts, data[:draft_id])
      Geometry.cell!(data[:cell_id], draft[:world_id])
      Geometry.land!(data[:cell_id], draft[:id])
      enum!(data[:kind], ['village', 'citadel', 'harbor'], 'settlement kind')
    end

    def self.event!(data)
      draft = Catalog.find(:atlas_drafts, data[:draft_id])
      Catalog.integer!(data[:year], 0, draft[:year], 'Event year')
      parent = draft[:base_snapshot_id] && Catalog.find(:era_snapshots, draft[:base_snapshot_id])
      raise MK::Conflict, 'A branch event must follow its parent era.' if parent && data[:year] <= parent[:year]

      Geometry.ids(data[:cells], empty: true).each { |id| Geometry.cell!(id, draft[:world_id]) }
    end

    def self.deletable!(table, old)
      Catalog.draft!(old[:draft_id]) if old[:draft_id]
      delete_draft!(old) if table == :atlas_drafts
      delete_world!(old) if table == :worlds
    end

    def self.delete_draft!(old)
      Catalog.draft!(old[:id])
      tables = [:settlements, :road_segments, :river_segments, :territory_drafts, :historical_events, :change_proposals]
      raise MK::Conflict, 'Remove this draft’s map records before deleting it.' unless tables.all? { |t| DB[t].where(draft_id: old[:id]).empty? }

      DB[:terrain_revisions].where(draft_id: old[:id]).delete
    end

    def self.delete_world!(old)
      unless DB[:atlas_drafts].where(world_id: old[:id]).empty? && DB[:factions].where(world_id: old[:id]).empty?
        raise MK::Conflict, 'A world with drafts or factions cannot be removed.'
      end

      DB[:hex_cells].where(world_id: old[:id]).delete
    end
  end
end
