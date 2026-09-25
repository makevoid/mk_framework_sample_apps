# frozen_string_literal: true

require_relative '../app'
module SampleApp30
  module Seeds
    def self.run
      return unless World.empty?

      Catalog.transaction do
        world = World.create(name: 'The Lumen Marches', description: 'A hand-drawn fictional borderland between the Amber Reach and the reedwater coast.', width: 6, height: 4)
        4.times { |r| 6.times { |q| HexCell.create(world_id: world.id, q: q, r: r) } }
        first, second = factions(world)
        draft = AtlasDraft.create(world_id: world.id, title: 'The founding atlas', year: 80)
        terrain(draft)
        places(draft)
        TerritoryDraft.create(draft_id: draft.id, faction_id: first.id, cells: '[2,3,8,9]', allow_enclaves: false)
        TerritoryDraft.create(draft_id: draft.id, faction_id: second.id, cells: '[15,16,21,22]', allow_enclaves: false)
        HistoricalEvent.create(draft_id: draft.id, year: 80, title: 'The bridgeward accord',
                               description: 'Two fictional communities agree their first borders and keep the river road open.', cells: '[9,15]')
        snapshot = Eras.publish(id: draft.id, version: draft.version, title: 'Year 80 · The bridgeward accord')
        Eras.branch(id: snapshot[:id], year: 100, title: 'The unwritten century')
      end
    end

    def self.factions(world)
      first = Faction.create(world_id: world.id, name: 'The Amber Reach', description: 'The sun-banner towns of the western road.', color: 'coral', crest: 'sun')
      second = Faction.create(world_id: world.id, name: 'The Reed Covenant', description: 'The heron-banner communities beside the eastern marsh.', color: 'teal', crest: 'heron')
      Faction.create(world_id: world.id, name: 'The Moonward League', description: 'Independent observatories and highland travelers.', color: 'violet', crest: 'moon')
      [first, second]
    end

    def self.terrain(draft)
      HexCell.order(:id).each do |cell|
        type = if [6, 12, 18, 20, 24].include?(cell.id)
                 'water'
               elsif [1, 4].include?(cell.id)
                 'mountain'
               elsif [7, 13, 17].include?(cell.id)
                 'forest'
               else
                 cell.id == 19 ? 'marsh' : 'grassland'
               end
        TerrainRevision.create(draft_id: draft.id, cell_id: cell.id, terrain: type, outlet: cell.id == 20)
      end
    end

    def self.places(draft)
      Settlement.create(draft_id: draft.id, cell_id: 3, name: 'Asterwatch', kind: 'citadel', description: 'A warm stone citadel above the old amber road.')
      Settlement.create(draft_id: draft.id, cell_id: 9, name: 'Mossmere', kind: 'village', description: 'A small woodland market around an ancient oak.')
      Settlement.create(draft_id: draft.id, cell_id: 21, name: 'Reedhaven', kind: 'harbor', description: 'A quiet settlement of wooden quays beside the outlet lake.')
      [[3, 9], [9, 15], [15, 21]].each { |from, to| RoadSegment.create(draft_id: draft.id, from_cell_id: from, to_cell_id: to, name: 'The amber road') }
      [[2, 8], [8, 14], [14, 20]].each { |from, to| RiverSegment.create(draft_id: draft.id, from_cell_id: from, to_cell_id: to, name: 'The Silverthread') }
    end
  end
end
