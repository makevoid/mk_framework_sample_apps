# frozen_string_literal: true

require_relative 'model_registry'
module SampleApp30
  module Catalog
    SCHEMAS = {
      worlds: { name: String, description: String, width: Integer, height: Integer },
      factions: { world_id: Integer, name: String, description: String, color: String, crest: String },
      atlas_drafts: { world_id: Integer, title: String, year: Integer },
      settlements: { draft_id: Integer, cell_id: Integer, name: String, kind: String, description: String },
      road_segments: { draft_id: Integer, from_cell_id: Integer, to_cell_id: Integer, name: String },
      river_segments: { draft_id: Integer, from_cell_id: Integer, to_cell_id: Integer, name: String },
      territory_drafts: { draft_id: Integer, faction_id: Integer, cells: String, allow_enclaves: [TrueClass, FalseClass] },
      historical_events: { draft_id: Integer, year: Integer, title: String, description: String, cells: String },
      change_proposals: { draft_id: Integer, title: String, description: String, kind: String, subject_id: Integer, value: String, event_title: String }
    }.freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has protected dependencies or already exists.'
    end

    def self.find(table, id) = DB[table][id: id] || raise(MK::NotFound, "Missing #{table} record.")
    def self.rows(table, **scope) = DB[table].where(scope).order(:id).all

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload the atlas before saving.' unless input[:version] == record[:version]
    end

    def self.integer!(value, low, high, label)
      raise MK::BadRequest, "#{label} must be a whole number from #{low} to #{high}." unless value.is_a?(Integer) && value.between?(low, high)
    end

    def self.bounded(input)
      raise MK::BadRequest, 'Text is limited to 20000 characters.' if input.values.any? { |v| v.is_a?(String) && v.length > 20_000 }

      input
    end

    def self.draft!(id)
      draft = find(:atlas_drafts, id)
      raise MK::Conflict, 'This era is published. Branch its snapshot to imagine another history.' unless draft[:status] == 'draft'

      draft
    end

    def self.touch(draft_id)
      draft = AtlasDraft[draft_id]
      draft.update(version: draft.version + 1)
    end

    def self.create(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        Validation.guard(table, input)
        record = MODELS.fetch(table).create(input).values
        if table == :worlds
          record[:height].times { |r| record[:width].times { |q| HexCell.create(world_id: record[:id], q: q, r: r) } }
        elsif table == :atlas_drafts
          rows(:hex_cells, world_id: record[:world_id]).each { |cell| TerrainRevision.create(draft_id: record[:id], cell_id: cell[:id], terrain: 'grassland', outlet: false) }
        end
        touch(record[:draft_id]) if record[:draft_id]
        record
      end
    end

    def self.update(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        data = old.merge(input)
        Validation.guard(table, data, old)
        record = MODELS.fetch(table)[old[:id]].update(data.slice(*SCHEMAS.fetch(table).keys).merge(version: old[:version] + 1)).values
        touch(record[:draft_id]) if record[:draft_id]
        record
      end
    end

    def self.delete(request, table)
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        Validation.deletable!(table, old)
        touch(old[:draft_id]) if old[:draft_id]
        MODELS.fetch(table)[old[:id]].destroy
        { deleted: true }
      end
    end

    def self.index(request, table)
      page = request.page
      { records: DB[table].order(:id).limit(page[:limit], page[:offset]).all, total: DB[table].count }
    end

    def self.show(request, table) = { record: find(table, request.path_params[:id]) }
  end
end
