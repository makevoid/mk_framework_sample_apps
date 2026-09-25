# frozen_string_literal: true

module SampleApp30
  MODELS = {
    worlds: World,
    hex_cells: HexCell,
    factions: Faction,
    atlas_drafts: AtlasDraft,
    terrain_revisions: TerrainRevision,
    settlements: Settlement,
    road_segments: RoadSegment,
    river_segments: RiverSegment,
    territory_drafts: TerritoryDraft,
    historical_events: HistoricalEvent,
    change_proposals: ChangeProposal,
    era_snapshots: EraSnapshot
  }.freeze
end
