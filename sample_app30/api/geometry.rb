# frozen_string_literal: true

require 'set' # rubocop:disable Lint/RedundantRequireStatement -- Supports Ruby 3.3.

module SampleApp30
  module Geometry
    DIRECTIONS = [[1, 0], [-1, 0], [0, 1], [0, -1], [1, -1], [-1, 1]].freeze
    TERRAINS = ['grassland', 'forest', 'mountain', 'desert', 'water', 'marsh'].freeze

    def self.positive_id?(id) = id.is_a?(Integer) && id.positive?

    def self.unique?(list) = list.uniq == list

    def self.valid_ids?(list, minimum)
      list.is_a?(Array) && list.length.between?(minimum, 64) && list.all? { |id| positive_id?(id) } && unique?(list)
    end

    def self.ids(text, empty: false)
      list = JSON.parse(text.to_s)
      valid = valid_ids?(list, empty ? 0 : 1)
      raise MK::BadRequest, 'Choose distinct positive hex-cell IDs, up to 64.' unless valid

      list
    rescue JSON::ParserError
      raise MK::BadRequest, 'Cells must be a JSON-array string.'
    end

    def self.cell!(id, world_id)
      cell = Catalog.find(:hex_cells, id)
      raise MK::BadRequest, 'Choose a hex cell in this world.' unless cell[:world_id] == world_id

      cell
    end

    def self.adjacent?(first, second) = DIRECTIONS.include?([second[:q] - first[:q], second[:r] - first[:r]])

    def self.connected?(cells)
      points = cells.map { |cell| [cell[:q], cell[:r]] }.to_set
      queue = [points.first]
      seen = Set.new
      until queue.empty?
        point = queue.shift
        next if seen.include?(point)

        seen.add(point)
        DIRECTIONS.each do |dq, dr|
          neighbor = [point[0] + dq, point[1] + dr]
          queue << neighbor if points.include?(neighbor) && !seen.include?(neighbor)
        end
      end
      seen.length == points.length
    end

    def self.terrain(draft_id)
      Catalog.rows(:terrain_revisions, draft_id: draft_id).each_with_object({}) { |revision, result| result[revision[:cell_id]] = revision }
    end

    def self.land!(cell_id, draft_id)
      raise MK::Conflict, 'Settlements, roads and territories need land hexes, not water.' if terrain(draft_id).fetch(cell_id)[:terrain] == 'water'
    end

    def self.edge!(data, land: false)
      draft = Catalog.find(:atlas_drafts, data[:draft_id])
      first = cell!(data[:from_cell_id], draft[:world_id])
      second = cell!(data[:to_cell_id], draft[:world_id])
      raise MK::Conflict, 'Segments connect two adjacent hex cells.' unless adjacent?(first, second)

      [first, second].each { |cell| land!(cell[:id], draft[:id]) } if land
    end

    def self.territory!(data, old = nil)
      draft = Catalog.find(:atlas_drafts, data[:draft_id])
      faction = Catalog.find(:factions, data[:faction_id])
      raise MK::BadRequest, 'Choose a faction in this world.' unless faction[:world_id] == draft[:world_id]

      cells = ids(data[:cells]).map { |id| cell!(id, draft[:world_id]) }
      cells.each { |cell| land!(cell[:id], draft[:id]) }
      raise MK::Conflict, 'A territory must be connected through hex edges, unless enclaves are explicitly allowed.' unless data[:allow_enclaves] || connected?(cells)

      no_overlap!(data, cells, old)
    end

    def self.no_overlap!(data, cells, old)
      others = DB[:territory_drafts].where(draft_id: data[:draft_id]).exclude(id: old&.fetch(:id)).all
      raise MK::Conflict, 'These hexes overlap another faction’s territory.' if others.any? { |other| (ids(other[:cells]) & cells.map { |c| c[:id] }).any? }
    end
  end
end
