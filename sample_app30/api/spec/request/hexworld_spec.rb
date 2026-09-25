# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Hexworld atlas HTTP contract' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(SampleApp30::ROOT, 'config.ru'))
  def json = JSON.parse(last_response.body)

  def fixture
    world = World.create(name: 'Test March', description: 'A fictional hex region.', width: 3, height: 3)
    3.times { |r| 3.times { |q| HexCell.create(world_id: world.id, q: q, r: r) } }
    draft = AtlasDraft.create(world_id: world.id, title: 'First map', year: 100)
    HexCell.order(:id).each { |c| TerrainRevision.create(draft_id: draft.id, cell_id: c.id, terrain: 'grassland', outlet: false) }
    faction = Faction.create(world_id: world.id, name: 'Sun towns', description: 'Fictional faction.', color: 'coral', crest: 'sun')
    [world, draft, faction]
  end

  def event_for(draft)
    HistoricalEvent.create(draft_id: draft.id, year: draft.year, title: 'The beginning', description: 'A fictional event explains this era.', cells: '[]')
  end

  def published_fixture
    world, draft, faction = fixture
    TerritoryDraft.create(draft_id: draft.id, faction_id: faction.id, cells: '[1,2]', allow_enclaves: false)
    event_for(draft)
    snapshot = Catalog.transaction { Eras.publish(id: draft.id, version: draft.version, title: 'The first era') }
    [world, draft, faction, snapshot]
  end
  before { header 'CONTENT_TYPE', 'application/json' }

  it 'boots with an empty atlas and no implicit seed' do
    get '/atlas'
    expect(last_response.status).to eq(200)
    expect(json).to eq({ 'worlds' => [], 'world' => nil })
  end

  it 'creates a complete axial grid with the published framework' do
    post '/worlds', JSON.generate(name: 'New atlas', description: 'A manually shaped world.', width: 3, height: 2)
    expect(last_response.status).to eq(201)
    expect(HexCell.count).to eq(6)
    expect(HexCell.order(:id).last.values.values_at(:q, :r)).to eq([2, 1])
    expect(Gem.loaded_specs.fetch('mk_framework').version.to_s).to eq('0.2.5')
  end

  it 'rejects a grid outside the bounded dimensions atomically' do
    post '/worlds', JSON.generate(name: 'Too wide', description: 'A failed creation.', width: 9, height: 2)
    expect(last_response.status).to eq(400)
    expect(World.count).to eq(0)
  end

  it 'updates a world name through PATCH while preserving other fields' do
    world, = fixture
    patch "/worlds/#{world.id}", JSON.generate(version: 1, name: 'Renamed atlas')
    expect(last_response.status).to eq(200)
    expect(world.refresh.name).to eq('Renamed atlas')
    expect(world.width).to eq(3)
  end

  it 'rejects a dimension change through PUT without saving it' do
    world, = fixture
    put "/worlds/#{world.id}", JSON.generate(version: 1, width: 4)
    expect(last_response.status).to eq(409)
    expect(world.refresh.width).to eq(3)
    expect(world.version).to eq(1)
  end

  it 'rejects stale edits and non-JSON writes' do
    world, = fixture
    patch "/worlds/#{world.id}", JSON.generate(version: 0, name: 'Old edit')
    expect(last_response.status).to eq(409)
    header 'CONTENT_TYPE', 'text/plain'
    patch "/worlds/#{world.id}", JSON.generate(version: 1, name: 'Wrong media')
    expect(last_response.status).to eq(400)
    expect(world.refresh.name).to eq('Test March')
  end

  it 'creates a fresh draft with a complete manual terrain revision set' do
    world, = fixture
    post '/atlas_drafts', JSON.generate(world_id: world.id, title: 'Blank alternative', year: 200)
    expect(last_response.status).to eq(201)
    expect(TerrainRevision.where(draft_id: json['id']).count).to eq(9)
    expect(TerrainRevision.where(draft_id: json['id']).select_map(:terrain).uniq).to eq(['grassland'])
  end

  it 'appends terrain revisions and rejects stale painting without rewriting history' do
    _, draft, = fixture
    post '/actions', JSON.generate(action: 'paint', id: draft.id, version: 1, cell_id: 1, terrain: 'forest', outlet: false)
    expect(last_response.status).to eq(201)
    expect(TerrainRevision.where(draft_id: draft.id, cell_id: 1).count).to eq(2)
    post '/actions', JSON.generate(action: 'paint', id: draft.id, version: 1, cell_id: 1, terrain: 'desert', outlet: false)
    expect(last_response.status).to eq(409)
    expect(Geometry.terrain(draft.id).fetch(1)[:terrain]).to eq('forest')
  end

  it 'requires a configured outlet to be water terrain' do
    _, draft, = fixture
    post '/actions', JSON.generate(action: 'paint', id: draft.id, version: 1, cell_id: 9, terrain: 'forest', outlet: true)
    expect(last_response.status).to eq(400)
    expect(draft.refresh.version).to eq(1)
  end

  it 'accepts axial diagonal neighbors and canonicalizes undirected roads' do
    _, draft, = fixture
    post '/road_segments', JSON.generate(draft_id: draft.id, from_cell_id: 4, to_cell_id: 2, name: 'The diagonal road')
    expect(last_response.status).to eq(201)
    expect(json.values_at('from_cell_id', 'to_cell_id')).to eq([2, 4])
    post '/road_segments', JSON.generate(draft_id: draft.id, from_cell_id: 2, to_cell_id: 4, name: 'Duplicate reverse')
    expect(last_response.status).to eq(409)
    expect(RoadSegment.count).to eq(1)
  end

  it 'rejects nonadjacent roads and roads on water' do
    _, draft, = fixture
    post '/road_segments', JSON.generate(draft_id: draft.id, from_cell_id: 1, to_cell_id: 9, name: 'Too far')
    expect(last_response.status).to eq(409)
    TerrainRevision.create(draft_id: draft.id, cell_id: 2, terrain: 'water', outlet: false)
    post '/road_segments', JSON.generate(draft_id: draft.id, from_cell_id: 1, to_cell_id: 2, name: 'Underwater')
    expect(last_response.status).to eq(409)
    expect(RoadSegment.count).to eq(0)
  end

  it 'rejects settlements on water and preserves valid settlement changes' do
    _, draft, = fixture
    TerrainRevision.create(draft_id: draft.id, cell_id: 2, terrain: 'water', outlet: false)
    post '/settlements', JSON.generate(draft_id: draft.id, cell_id: 2, name: 'Sunken', kind: 'village', description: 'Invalid place.')
    expect(last_response.status).to eq(409)
    post '/settlements', JSON.generate(draft_id: draft.id, cell_id: 1, name: 'Hillstead', kind: 'village', description: 'A small village.')
    expect(last_response.status).to eq(201)
    patch "/settlements/#{json['id']}", JSON.generate(version: 1, name: 'New Hillstead')
    expect(last_response.status).to eq(200)
    expect(Settlement.first.name).to eq('New Hillstead')
  end

  it 'rejects a directed river cycle atomically' do
    _, draft, = fixture
    RiverSegment.create(draft_id: draft.id, from_cell_id: 1, to_cell_id: 2, name: 'River')
    RiverSegment.create(draft_id: draft.id, from_cell_id: 2, to_cell_id: 4, name: 'River')
    post '/river_segments', JSON.generate(draft_id: draft.id, from_cell_id: 4, to_cell_id: 1, name: 'Loop')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('cycle')
    expect(RiverSegment.count).to eq(2)
  end

  it 'allows confluences but refuses two downstream branches from one hex' do
    _, draft, = fixture
    RiverSegment.create(draft_id: draft.id, from_cell_id: 1, to_cell_id: 2, name: 'First stream')
    post '/river_segments', JSON.generate(draft_id: draft.id, from_cell_id: 4, to_cell_id: 2, name: 'Joining stream')
    expect(last_response.status).to eq(201)
    post '/river_segments', JSON.generate(draft_id: draft.id, from_cell_id: 1, to_cell_id: 4, name: 'Second downstream')
    expect(last_response.status).to eq(409)
  end

  it 'requires every river terminal to reach an outlet before publishing' do
    _, draft, = fixture
    RiverSegment.create(draft_id: draft.id, from_cell_id: 1, to_cell_id: 2, name: 'Unfinished river')
    event_for(draft)
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 1, title: 'Incomplete era')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('configured water outlet')
    expect(EraSnapshot.count).to eq(0)
    expect(draft.refresh.status).to eq('draft')
    post '/actions', JSON.generate(action: 'paint', id: draft.id, version: 1, cell_id: 2, terrain: 'water', outlet: true)
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 2, title: 'Completed river era')
    expect(last_response.status).to eq(201)
    expect(EraSnapshot.count).to eq(1)
  end

  it 'rejects a river flowing out of a configured outlet' do
    _, draft, = fixture
    TerrainRevision.create(draft_id: draft.id, cell_id: 1, terrain: 'water', outlet: true)
    post '/river_segments', JSON.generate(draft_id: draft.id, from_cell_id: 1, to_cell_id: 2, name: 'Upstream outlet')
    expect(last_response.status).to eq(409)
  end

  it 'rejects disconnected territory until enclave permission is explicit' do
    _, draft, faction = fixture
    post '/territory_drafts', JSON.generate(draft_id: draft.id, faction_id: faction.id, cells: '[1,9]', allow_enclaves: false)
    expect(last_response.status).to eq(409)
    expect(TerritoryDraft.count).to eq(0)
    post '/territory_drafts', JSON.generate(draft_id: draft.id, faction_id: faction.id, cells: '[1,9]', allow_enclaves: true)
    expect(last_response.status).to eq(201)
    expect(TerritoryDraft.first.allow_enclaves).to eq(true)
  end

  it 'rejects overlapping faction territories without changing either border' do
    world, draft, faction = fixture
    second = Faction.create(world_id: world.id, name: 'Reed towns', description: 'Another faction.', color: 'teal', crest: 'heron')
    TerritoryDraft.create(draft_id: draft.id, faction_id: faction.id, cells: '[1,2]', allow_enclaves: false)
    post '/territory_drafts', JSON.generate(draft_id: draft.id, faction_id: second.id, cells: '[2,3]', allow_enclaves: false)
    expect(last_response.status).to eq(409)
    expect(TerritoryDraft.count).to eq(1)
  end

  it 'rejects foreign-world and duplicate territory cells' do
    _, draft, faction = fixture
    other = World.create(name: 'Other', description: 'Another world.', width: 2, height: 2)
    cell = HexCell.create(world_id: other.id, q: 0, r: 0)
    post '/territory_drafts', JSON.generate(draft_id: draft.id, faction_id: faction.id, cells: JSON.generate([cell.id]), allow_enclaves: false)
    expect(last_response.status).to eq(400)
    post '/territory_drafts', JSON.generate(draft_id: draft.id, faction_id: faction.id, cells: '[1,1]', allow_enclaves: false)
    expect(last_response.status).to eq(400)
  end

  it 'revalidates geography after painting a settlement cell as water' do
    _, draft, = fixture
    Settlement.create(draft_id: draft.id, cell_id: 1, name: 'Hillstead', kind: 'village', description: 'A small village.')
    event_for(draft)
    post '/actions', JSON.generate(action: 'paint', id: draft.id, version: 1, cell_id: 1, terrain: 'water', outlet: true)
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 2, title: 'Sunken era')
    expect(last_response.status).to eq(409)
    expect(EraSnapshot.count).to eq(0)
  end

  it 'requires an event and rejects out-of-era event dates' do
    _, draft, = fixture
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 1, title: 'No history')
    expect(last_response.status).to eq(409)
    post '/historical_events', JSON.generate(draft_id: draft.id, year: 101, title: 'Too late', description: 'A future event.', cells: '[]')
    expect(last_response.status).to eq(400)
  end

  it 'publishes the complete map once and locks its mutable draft records' do
    _, draft, faction = fixture
    territory = TerritoryDraft.create(draft_id: draft.id, faction_id: faction.id, cells: '[1,2]', allow_enclaves: false)
    event_for(draft)
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 1, title: 'Preserved first era')
    expect(last_response.status).to eq(201)
    saved = EraSnapshot.first
    expect(JSON.parse(saved.manifest)['territory_drafts'][0]['cells']).to eq('[1,2]')
    expect(Digest::SHA256.hexdigest(saved.manifest)).to eq(saved.fingerprint)
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 2, title: 'Duplicate')
    expect(last_response.status).to eq(409)
    patch "/territory_drafts/#{territory.id}", JSON.generate(version: 1, cells: '[1,2,3]')
    expect(last_response.status).to eq(409)
    post '/actions', JSON.generate(action: 'paint', id: draft.id, version: 2, cell_id: 1, terrain: 'forest', outlet: false)
    expect(last_response.status).to eq(409)
    expect(EraSnapshot.count).to eq(1)
  end

  it 'branches exact parent geography without copying old events or proposals' do
    _, _, _, snapshot = published_fixture
    post '/actions', JSON.generate(action: 'branch', id: snapshot[:id], year: 150, title: 'An alternate future')
    expect(last_response.status).to eq(201)
    branch = AtlasDraft[json['record']['id']]
    expect(branch.base_snapshot_id).to eq(snapshot[:id])
    expect(branch.status).to eq('draft')
    expect(Geometry.terrain(branch.id).values.map { |r| r.values_at(:cell_id, :terrain, :outlet) }).to eq(Geometry.terrain(snapshot[:draft_id]).values.map { |r|
      r.values_at(:cell_id, :terrain, :outlet)
    })
    expect(TerritoryDraft.where(draft_id: branch.id).first.cells).to eq('[1,2]')
    expect(HistoricalEvent.where(draft_id: branch.id).count).to eq(0)
    expect(ChangeProposal.where(draft_id: branch.id).count).to eq(0)
  end

  it 'rejects a branch at or before its parent era and old branch events' do
    _, _, _, snapshot = published_fixture
    post '/actions', JSON.generate(action: 'branch', id: snapshot[:id], year: 100, title: 'Backwards')
    expect(last_response.status).to eq(400)
    branch = Catalog.transaction { Eras.branch(id: snapshot[:id], year: 150, title: 'A later branch') }
    post '/historical_events', JSON.generate(draft_id: branch[:id], year: 99, title: 'Old event', description: 'Before the parent.', cells: '[]')
    expect(last_response.status).to eq(409)
  end

  it 'keeps two alternative borders and their parent snapshot independent' do
    _, _, _, snapshot = published_fixture
    first = Catalog.transaction { Eras.branch(id: snapshot[:id], year: 150, title: 'Eastward') }
    second = Catalog.transaction { Eras.branch(id: snapshot[:id], year: 150, title: 'Southward') }
    a = TerritoryDraft.where(draft_id: first[:id]).first
    b = TerritoryDraft.where(draft_id: second[:id]).first
    patch "/territory_drafts/#{a.id}", JSON.generate(version: 1, cells: '[1,2,3]')
    expect(last_response.status).to eq(200)
    patch "/territory_drafts/#{b.id}", JSON.generate(version: 1, cells: '[1,2,4]')
    expect(last_response.status).to eq(200)
    event_for(AtlasDraft[first[:id]])
    event_for(AtlasDraft[second[:id]])
    post '/actions', JSON.generate(action: 'publish', id: first[:id], version: 2, title: 'Eastward era')
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'publish', id: second[:id], version: 2, title: 'Southward era')
    expect(last_response.status).to eq(201)
    expect(EraSnapshot[snapshot[:id]].manifest).to eq(snapshot[:manifest])
    expect(EraSnapshot.where(parent_id: snapshot[:id]).count).to eq(2)
    get '/atlas', world_id: snapshot[:world_id], draft_id: first[:id]
    expect(json['comparable'].length).to eq(2)
  end

  it 'refuses publication with unresolved proposals' do
    _, draft, faction = fixture
    event_for(draft)
    post '/change_proposals',
         JSON.generate(draft_id: draft.id, title: 'A suggested border', description: 'A proposal awaiting review.', kind: 'territory', subject_id: faction.id,
                       value: JSON.generate(cells: [1, 2], allow_enclaves: false), event_title: 'The new boundary')
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'publish', id: draft.id, version: 2, title: 'Too early')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('pending')
  end

  it 'atomically applies a territory proposal with its explanatory event' do
    _, draft, faction = fixture
    proposal = ChangeProposal.create(draft_id: draft.id, title: 'Western boundary', description: 'The villages agree a connected western territory.', kind: 'territory',
                                     subject_id: faction.id, value: JSON.generate(cells: [1, 2, 4], allow_enclaves: false), event_title: 'The western accord')
    post '/actions', JSON.generate(action: 'apply', id: proposal.id, version: 1, draft_version: 1)
    expect(last_response.status).to eq(201)
    expect(proposal.refresh.status).to eq('applied')
    expect(TerritoryDraft.first.cells).to eq('[1,2,4]')
    expect(HistoricalEvent.first.title).to eq('The western accord')
    expect(draft.refresh.version).to eq(2)
  end

  it 'rolls back an invalid proposal without applying its border or event' do
    _, draft, faction = fixture
    proposal = ChangeProposal.create(draft_id: draft.id, title: 'Disconnected border', description: 'A proposed disconnected border.', kind: 'territory', subject_id: faction.id,
                                     value: JSON.generate(cells: [1, 9], allow_enclaves: false), event_title: 'An impossible border')
    post '/actions', JSON.generate(action: 'apply', id: proposal.id, version: 1, draft_version: 1)
    expect(last_response.status).to eq(409)
    expect(proposal.refresh.status).to eq('pending')
    expect(TerritoryDraft.count).to eq(0)
    expect(HistoricalEvent.count).to eq(0)
    expect(draft.refresh.version).to eq(1)
  end

  it 'rejects a proposal without mutating geography and refuses repeat resolution' do
    _, draft, faction = fixture
    proposal = ChangeProposal.create(draft_id: draft.id, title: 'Not adopted', description: 'A reviewed alternative.', kind: 'territory', subject_id: faction.id,
                                     value: JSON.generate(cells: [1, 9], allow_enclaves: false), event_title: 'Unused event')
    post '/actions', JSON.generate(action: 'reject', id: proposal.id, version: 1, draft_version: 1)
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'apply', id: proposal.id, version: 2, draft_version: 2)
    expect(last_response.status).to eq(409)
    expect(HistoricalEvent.count).to eq(0)
    expect(TerritoryDraft.count).to eq(0)
  end

  it 'rejects stale proposal application against a changed draft' do
    _, draft, faction = fixture
    proposal = ChangeProposal.create(draft_id: draft.id, title: 'Old suggestion', description: 'A stale proposal application.', kind: 'territory', subject_id: faction.id,
                                     value: JSON.generate(cells: [1], allow_enclaves: false), event_title: 'Old change')
    Catalog.touch(draft.id)
    post '/actions', JSON.generate(action: 'apply', id: proposal.id, version: 1, draft_version: 1)
    expect(last_response.status).to eq(409)
    expect(proposal.refresh.status).to eq('pending')
  end

  it 'applies a terrain proposal as a new revision and event' do
    _, draft, = fixture
    post '/change_proposals',
         JSON.generate(draft_id: draft.id, title: 'A new lake', description: 'A fictional event changes the terrain.', kind: 'terrain', subject_id: 9,
                       value: JSON.generate(terrain: 'water', outlet: true), event_title: 'The lake appears')
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'apply', id: json['id'], version: 1, draft_version: 2)
    expect(last_response.status).to eq(201)
    expect(Geometry.terrain(draft.id).fetch(9)[:outlet]).to eq(true)
    expect(HistoricalEvent.first.title).to eq('The lake appears')
  end

  it 'rejects malformed nested proposal values and nonboolean flags' do
    _, draft, = fixture
    post '/change_proposals',
         JSON.generate(draft_id: draft.id, title: 'Malformed', description: 'No object.', kind: 'terrain', subject_id: 9, value: '[]', event_title: 'Never applied')
    expect(last_response.status).to eq(400)
    post '/change_proposals',
         JSON.generate(draft_id: draft.id, title: 'Wrong flag', description: 'Not a boolean.', kind: 'terrain', subject_id: 9, value: '{"terrain":"water","outlet":"false"}',
                       event_title: 'Never applied')
    expect(last_response.status).to eq(400)
    expect(ChangeProposal.count).to eq(0)
  end

  it 'serves frozen map records after world notes change' do
    world, draft, _, snapshot = published_fixture
    patch "/worlds/#{world.id}", JSON.generate(version: 1, name: 'A new atlas name')
    expect(last_response.status).to eq(200)
    get '/atlas', world_id: world.id, draft_id: draft.id
    expect(last_response.status).to eq(200)
    expect(json['map']['world']['name']).to eq('Test March')
    expect(EraSnapshot[snapshot[:id]].manifest).to eq(snapshot[:manifest])
    expect(json['review']['errors']).to eq([])
  end

  it 'rejects snapshot rewrites through PATCH' do
    _, _, _, snapshot = published_fixture
    patch "/era_snapshots/#{snapshot[:id]}", JSON.generate(title: 'Rewrite')
    expect(last_response.status).to eq(405)
    expect(EraSnapshot[snapshot[:id]].manifest).to eq(snapshot[:manifest])
  end

  it 'rejects faction deletion through its read-only member route' do
    _, _, faction = fixture
    delete "/factions/#{faction.id}", JSON.generate(version: 1)
    expect(last_response.status).to eq(405)
    expect(Faction.count).to eq(1)
  end

  it 'rejects deletion of append-only terrain history' do
    fixture
    delete "/terrain_revisions/#{TerrainRevision.first.id}", JSON.generate(version: 1)
    expect(last_response.status).to eq(405)
    expect(TerrainRevision.count).to eq(9)
  end

  it 'preserves legacy POST updates and protects worlds with dependent drafts' do
    world, = fixture
    post "/worlds/#{world.id}", JSON.generate(version: 1, name: 'Legacy name')
    expect(last_response.status).to eq(200)
    delete "/worlds/#{world.id}", JSON.generate(version: 2)
    expect(last_response.status).to eq(409)
    expect(World.count).to eq(1)
  end

  it 'deletes an unused draft with its terrain history and paginates read resources' do
    _, draft, = fixture
    get '/hex_cells', limit: 2, offset: 3
    expect(last_response.status).to eq(200)
    expect(json['records'].length).to eq(2)
    expect(json['total']).to eq(9)
    delete "/atlas_drafts/#{draft.id}", JSON.generate(version: 1)
    expect(last_response.status).to eq(200)
    expect(TerrainRevision.count).to eq(0)
    expect(AtlasDraft.count).to eq(0)
  end
end
