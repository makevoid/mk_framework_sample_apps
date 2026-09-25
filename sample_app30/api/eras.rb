# frozen_string_literal: true

require 'digest'
module SampleApp30
  module Eras
    INPUT = { action: String, id: Integer, version: Integer, draft_version: Integer, title: String, year: Integer,
              cell_id: Integer, terrain: String, outlet: [TrueClass, FalseClass] }.freeze
    COPY = [:settlements, :road_segments, :river_segments, :territory_drafts].freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      Catalog.transaction do
        result = case input[:action]
                 when 'paint' then paint(input)
                 when 'publish' then publish(input)
                 when 'branch' then branch(input)
                 when 'apply' then Proposals.resolve(input, 'applied')
                 when 'reject' then Proposals.resolve(input, 'rejected')
                 else raise MK::BadRequest, 'Choose paint, publish, branch, apply or reject.'
                 end
        { record: result }
      end
    end

    def self.paint(input)
      draft = Catalog.draft!(input[:id])
      Catalog.version!(draft, input)
      data = terrain_data(draft, input)
      record = TerrainRevision.create(data).values
      Catalog.touch(draft[:id])
      record
    end

    def self.terrain_data(draft, input)
      Geometry.cell!(input[:cell_id], draft[:world_id])
      Validation.enum!(input[:terrain], Geometry::TERRAINS, 'terrain')
      outlet = input.fetch(:outlet, false)
      raise MK::BadRequest, 'A configured river outlet must use water terrain.' if outlet && input[:terrain] != 'water'

      { draft_id: draft[:id], cell_id: input[:cell_id], terrain: input[:terrain], outlet: outlet }
    end

    def self.review(draft)
      errors = []
      check = lambda do |&block|
        block.call
      rescue MK::BadRequest, MK::Conflict => err
        errors << err.message
      end
      Catalog.rows(:settlements, draft_id: draft[:id]).each { |row| check.call { Validation.settlement!(row) } }
      Catalog.rows(:road_segments, draft_id: draft[:id]).each { |row| check.call { Geometry.edge!(row, land: true) } }
      Catalog.rows(:territory_drafts, draft_id: draft[:id]).each { |row| check.call { Geometry.territory!(row, row) } }
      check.call { Rivers.complete!(draft[:id]) }
      review_events(draft, errors, check)
      { errors: errors.uniq, pending: DB[:change_proposals].where(draft_id: draft[:id], status: 'pending').count }
    end

    def self.review_events(draft, errors, check)
      events = Catalog.rows(:historical_events, draft_id: draft[:id])
      events.each { |row| check.call { Validation.event!(row) } }
      errors << 'Record at least one historical event to explain this era.' if events.empty?
    end

    def self.manifest(draft)
      world = Catalog.find(:worlds, draft[:world_id])
      result = { world: world, draft: draft, cells: Catalog.rows(:hex_cells, world_id: world[:id]),
                 terrain: Geometry.terrain(draft[:id]).values.sort_by { |row| row[:cell_id] },
                 factions: Catalog.rows(:factions, world_id: world[:id]), events: Catalog.rows(:historical_events, draft_id: draft[:id]),
                 proposals: Catalog.rows(:change_proposals, draft_id: draft[:id]) }
      COPY.each { |table| result[table] = Catalog.rows(table, draft_id: draft[:id]) }
      result
    end

    def self.publish(input)
      draft = Catalog.draft!(input[:id])
      Catalog.version!(draft, input)
      Validation.draft!(draft, draft)
      review = review(draft)
      raise MK::Conflict, review[:errors].join(' ') unless review[:errors].empty?
      raise MK::Conflict, 'Apply or reject every pending change proposal before publishing.' if review[:pending].positive?

      text = JSON.generate(Output.json(manifest(draft)))
      snapshot = EraSnapshot.create(world_id: draft[:world_id], draft_id: draft[:id], parent_id: draft[:base_snapshot_id], year: draft[:year],
                                    title: input[:title], manifest: text, fingerprint: Digest::SHA256.hexdigest(text)).values
      AtlasDraft[draft[:id]].update(status: 'published', version: draft[:version] + 1)
      snapshot
    end

    def self.branch(input)
      snapshot = Catalog.find(:era_snapshots, input[:id])
      Catalog.integer!(input[:year], snapshot[:year] + 1, 9999, 'Branch year')
      draft = AtlasDraft.create(world_id: snapshot[:world_id], base_snapshot_id: snapshot[:id], title: input[:title], year: input[:year]).values
      copy(JSON.parse(snapshot[:manifest]), draft)
      draft
    end

    def self.copy(source, draft)
      source.fetch('terrain').each do |row|
        TerrainRevision.create(draft_id: draft[:id], cell_id: row.fetch('cell_id'), terrain: row.fetch('terrain'), outlet: row.fetch('outlet'))
      end
      COPY.each do |table|
        source.fetch(table.to_s).each do |row|
          data = row.transform_keys(&:to_sym).slice(*Catalog::SCHEMAS.fetch(table).keys)
          MODELS.fetch(table).create(data.merge(draft_id: draft[:id]))
        end
      end
    end
  end
end
