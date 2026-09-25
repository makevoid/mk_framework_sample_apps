# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Aqueduct water network HTTP contract' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(SampleApp31::ROOT, 'config.ru'))
  def json = JSON.parse(last_response.body)
  before { header 'CONTENT_TYPE', 'application/json' }

  def fixture
    network = Network.create(name: 'Test Valley', description: '')
    revision = ScenarioRevision.create(network_id: network.id, title: 'Narrow channel', description: '')
    source = WaterNode.create(revision_id: revision.id, key: 'spring', name: 'Spring', kind: 'source', x: 10, y: 50, description: '')
    storage = WaterNode.create(revision_id: revision.id, key: 'cistern', name: 'Cistern', kind: 'reservoir', x: 40, y: 50, description: '')
    west = WaterNode.create(revision_id: revision.id, key: 'orchard', name: 'Orchard', kind: 'consumer', x: 80, y: 20, description: '')
    east = WaterNode.create(revision_id: revision.id, key: 'terrace', name: 'Terrace', kind: 'consumer', x: 80, y: 80, description: '')
    Channel.create(revision_id: revision.id, from_node_id: source.id, to_node_id: storage.id, name: 'Aqueduct', capacity: 20, loss_pct: 10)
    Channel.create(revision_id: revision.id, from_node_id: storage.id, to_node_id: west.id, name: 'West', capacity: 6, loss_pct: 0)
    Channel.create(revision_id: revision.id, from_node_id: storage.id, to_node_id: east.id, name: 'East', capacity: 2, loss_pct: 0)
    Reservoir.create(node_id: storage.id, capacity: 40, initial_units: 12)
    DemandProfile.create(node_id: west.id, units: 6)
    DemandProfile.create(node_id: east.id, units: 6)
    [network, revision]
  end

  def running_fixture
    network, revision = fixture
    run = Catalog.transaction { Scenario.start(id: revision.id, version: revision.version, title: 'Dry run') }
    [network, revision, run]
  end

  it 'boots without creating demo networks or runs' do
    get '/water_desk'
    expect(last_response.status).to eq(200)
    expect(json['networks']).to eq([])
    expect(json['map']).to be_nil
    expect(SimulationRun.count).to eq(0)
  end

  it 'creates a network and uses the latest published framework' do
    post '/networks', JSON.generate(name: 'New town', description: 'Fictional network')
    expect(last_response.status).to eq(201)
    expect(json).to include('name' => 'New town', 'version' => 1)
    expect(Network.count).to eq(1)
    expect(Gem.loaded_specs.fetch('mk_framework').version.to_s).to eq('0.2.5')
  end

  it 'updates a network with PATCH' do
    network, = fixture
    patch '/networks/1', JSON.generate(name: 'Revised valley', version: network.version)
    expect(last_response.status).to eq(200)
    expect(Network[1].name).to eq('Revised valley')
  end

  it 'updates a network with PUT and rejects a nonobject body' do
    fixture
    put '/networks/1', JSON.generate(name: 'New title', version: 1)
    expect(last_response.status).to eq(200)
    put '/networks/1', '[]'
    expect(last_response.status).to eq(400)
    expect(Network[1].name).to eq('New title')
  end

  it 'retains legacy POST member updates' do
    fixture
    post '/networks/1', JSON.generate(name: 'Legacy title', version: 1)
    expect(last_response.status).to eq(200)
    expect(Network[1].name).to eq('Legacy title')
  end

  it 'deletes an unused network with DELETE' do
    Network.create(name: 'Unused', description: '')
    delete '/networks/1', JSON.generate(version: 1)
    expect(last_response.status).to eq(200)
    expect(json).to eq('deleted' => true)
    expect(Network.count).to eq(0)
  end

  it 'protects parent records and rolls back version changes on failed deletion' do
    fixture
    version = ScenarioRevision[1].version
    delete '/water_nodes/2', JSON.generate(version: 1)
    expect(last_response.status).to eq(409)
    expect(WaterNode.count).to eq(4)
    expect(ScenarioRevision[1].version).to eq(version)
  end

  it 'rejects a stale channel edit without changing capacity' do
    fixture
    patch '/channels/3', JSON.generate(capacity: 6, version: 9)
    expect(last_response.status).to eq(409)
    expect(Channel[3].capacity).to eq(2)
  end

  it 'paginates the node register' do
    fixture
    get '/water_nodes?limit=2&offset=1'
    expect(last_response.status).to eq(200)
    expect(json['total']).to eq(4)
    expect(json['records'].map { |r| r['key'] }).to eq(['cistern', 'orchard'])
  end

  it 'rejects invalid pagination' do
    get '/channels?limit=-1'
    expect(last_response.status).to eq(400)
  end

  it 'rejects fractional channel capacity' do
    fixture
    patch '/channels/3', JSON.generate(capacity: 2.5, version: 1)
    expect(last_response.status).to eq(400)
    expect(Channel[3].capacity).to eq(2)
  end

  it 'rejects initial water beyond storage capacity' do
    fixture
    patch '/reservoirs/1', JSON.generate(initial_units: 41, version: 1)
    expect(last_response.status).to eq(400)
    expect(Reservoir[1].initial_units).to eq(12)
  end

  it 'protects node kinds and stable comparison keys' do
    fixture
    patch '/water_nodes/2', JSON.generate(kind: 'source', key: 'different', version: 1)
    expect(last_response.status).to eq(409)
    expect(WaterNode[2].key).to eq('cistern')
  end

  it 'rejects channels across scenario boundaries' do
    fixture
    revision = ScenarioRevision.create(network_id: 1, title: 'Other', description: '')
    node = WaterNode.create(revision_id: revision.id, key: 'other', name: 'Other', kind: 'junction', x: 20, y: 20, description: '')
    post '/channels', JSON.generate(revision_id: 1, from_node_id: 2, to_node_id: node.id, name: 'Wrong scope', capacity: 2, loss_pct: 0)
    expect(last_response.status).to eq(409)
    expect(Channel.count).to eq(3)
  end

  it 'rejects a directed cycle atomically' do
    fixture
    junction = WaterNode.create(revision_id: 1, key: 'gate', name: 'Gate', kind: 'junction', x: 60, y: 50, description: '')
    Channel.create(revision_id: 1, from_node_id: 2, to_node_id: junction.id, name: 'Out', capacity: 2, loss_pct: 0)
    post '/channels', JSON.generate(revision_id: 1, from_node_id: junction.id, to_node_id: 2, name: 'Cycle', capacity: 2, loss_pct: 0)
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('cycle')
    expect(Channel.count).to eq(4)
  end

  it 'rejects incoming channels to a source' do
    fixture
    post '/channels', JSON.generate(revision_id: 1, from_node_id: 2, to_node_id: 1, name: 'Back', capacity: 2, loss_pct: 0)
    expect(last_response.status).to eq(409)
    expect(Channel.count).to eq(3)
  end

  it 'rejects a run without complete reservoir configuration' do
    fixture
    Reservoir[1].destroy
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Incomplete')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('Configure storage')
    expect(SimulationRun.count).to eq(0)
  end

  it 'starts an immutable run and rechecks the scenario version' do
    fixture
    patch '/channels/3', JSON.generate(capacity: 6, version: 1)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Old review')
    expect(last_response.status).to eq(409)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Current review')
    expect(last_response.status).to eq(201)
    expect(json['record']['fingerprint']).to match(/\A[a-f0-9]{64}\z/)
    expect(json['record']['turn']).to eq(0)
  end

  it 'balances the whole turn including losses and reservoir storage' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('opening' => 12, 'inflow' => 10, 'delivered' => 8, 'lost' => 1, 'spilled' => 0, 'closing' => 13, 'shortage' => 4)
    expect(FlowEntry.count).to eq(3)
    expect(StorageState.first.closing).to eq(13)
    expect(ShortageEvent.first.values).to include(node_key: 'terrace', unmet: 4)
    expect(SimulationRun[1].turn).to eq(1)
  end

  it 'rejects an already resolved turn without duplicate ledger rows' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    expect(last_response.status).to eq(409)
    expect(TurnInput.count).to eq(1)
    expect(FlowEntry.count).to eq(3)
  end

  it 'requires explicit input for every frozen source' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{}')
    expect(last_response.status).to eq(400)
    expect(TurnInput.count).to eq(0)
    expect(SimulationRun[1].version).to eq(1)
  end

  it 'rejects noninteger inflow without storing a partial turn' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":1.5}')
    expect(last_response.status).to eq(400)
    expect(StorageState.count).to eq(0)
  end

  it 'rejects inflow for a consumer rather than treating it as a source' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10,"terrace":20}')
    expect(last_response.status).to eq(400)
    expect(TurnInput.count).to eq(0)
  end

  it 'accounts for spill when the source exceeds channel capacity' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":100}')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('opening' => 12, 'inflow' => 100, 'delivered' => 8, 'lost' => 2, 'spilled' => 80, 'closing' => 22)
  end

  it 'spills reservoir water above capacity after channel allocation' do
    fixture
    Reservoir[1].update(initial_units: 40)
    Catalog.transaction { Scenario.start(id: 1, version: 1, title: 'Full reservoir') }
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":20}')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('opening' => 40, 'inflow' => 20, 'delivered' => 8, 'lost' => 2, 'spilled' => 10, 'closing' => 40)
  end

  it 'serves a higher-priority branch first when storage is scarce' do
    fixture
    Reservoir[1].update(initial_units: 0)
    AllocationRule.create(channel_id: 3, priority: 1)
    Catalog.transaction { Scenario.start(id: 1, version: 1, title: 'Terrace first') }
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":4}')
    expect(last_response.status).to eq(201)
    expect(FlowEntry.where(channel_id: 3).first.received).to eq(2)
    expect(FlowEntry.where(channel_id: 2).first.received).to eq(2)
    expect(ShortageEvent.where(node_key: 'orchard').first.unmet).to eq(4)
  end

  it 'preserves frozen capacities after the live channel changes' do
    running_fixture
    fingerprint = SimulationRun[1].fingerprint
    patch '/channels/3', JSON.generate(capacity: 6, version: 1)
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    expect(last_response.status).to eq(201)
    expect(json['record']['shortage']).to eq(4)
    expect(SimulationRun[1].fingerprint).to eq(fingerprint)
  end

  it 'branches the exact saved scenario after later live changes' do
    running_fixture
    patch '/channels/3', JSON.generate(capacity: 6, version: 1)
    post '/actions', JSON.generate(action: 'branch', id: 1, title: 'Preserved baseline')
    expect(last_response.status).to eq(201)
    revision = json['record']['id']
    expect(WaterNode.where(revision_id: revision).order(:id).select_map(:key)).to eq(['spring', 'cistern', 'orchard', 'terrace'])
    expect(Channel.where(revision_id: revision).order(:id).last.capacity).to eq(2)
    expect(Reservoir.order(:id).last.initial_units).to eq(12)
    expect(SimulationRun.count).to eq(1)
  end

  it 'replays the same frozen scenario and inputs with exact results' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Replay')
    post '/actions', JSON.generate(action: 'advance', id: 2, version: 1, inputs: '{"spring":10}')
    expect(last_response.status).to eq(201)
    expect(TurnInput[2].values.slice(:opening, :inflow, :delivered, :lost, :spilled, :closing, :shortage,
                                     :ledger)).to eq(TurnInput[1].values.slice(:opening, :inflow, :delivered, :lost, :spilled, :closing, :shortage, :ledger))
  end

  it 'compares a widened branch using the same dry input' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    post '/actions', JSON.generate(action: 'branch', id: 1, title: 'Wide east')
    patch '/channels/6', JSON.generate(capacity: 6, version: 1)
    post '/actions', JSON.generate(action: 'start', id: 2, version: 2, title: 'Widened dry run')
    post '/actions', JSON.generate(action: 'advance', id: 2, version: 1, inputs: '{"spring":10}')
    get '/water_desk?network_id=1&run_id=2&compare_id=1'
    expect(last_response.status).to eq(200)
    expect(json['comparison']).to include('same_inputs' => true)
    expect(json['comparison']['first']).to include('shortage' => 0, 'delivered' => 12, 'closing' => 9)
    expect(json['comparison']['second']).to include('shortage' => 4, 'delivered' => 8, 'closing' => 13)
  end

  it 'marks comparisons with unequal inputs as unmatched' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Wet alternative')
    post '/actions', JSON.generate(action: 'advance', id: 2, version: 1, inputs: '{"spring":20}')
    get '/water_desk?network_id=1&run_id=2&compare_id=1'
    expect(last_response.status).to eq(200)
    expect(json['comparison']['same_inputs']).to eq(false)
  end

  it 'finishes a run and rejects subsequent turns' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    post '/actions', JSON.generate(action: 'finish', id: 1, version: 2)
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 3, inputs: '{"spring":10}')
    expect(last_response.status).to eq(409)
    expect(TurnInput.count).to eq(1)
  end

  it 'rejects finishing an empty run' do
    running_fixture
    post '/actions', JSON.generate(action: 'finish', id: 1, version: 1)
    expect(last_response.status).to eq(409)
    expect(SimulationRun[1].status).to eq('running')
  end

  it 'keeps result ledgers read-only through the API' do
    running_fixture
    post '/turn_inputs', JSON.generate(run_id: 1, number: 1)
    expect(last_response.status).to eq(405)
    expect(TurnInput.count).to eq(0)
  end

  it 'keeps frozen runs read-only through member PATCH' do
    running_fixture
    patch '/simulation_runs/1', JSON.generate(manifest: '{}', version: 1)
    expect(last_response.status).to eq(405)
    expect(JSON.parse(SimulationRun[1].manifest)['nodes'].length).to eq(4)
  end

  it 'reloads an earlier turn with its matching flow and storage records' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 2, inputs: '{"spring":0}')
    get '/water_desk?network_id=1&run_id=1&turn=1'
    expect(last_response.status).to eq(200)
    expect(json['selected_turn']['number']).to eq(1)
    expect(json['storage'][0]['closing']).to eq(13)
    expect(json['flows'].length).to eq(3)
    expect(json['turns'].length).to eq(2)
  end
  it 'finishes the bounded run automatically after its 120th turn' do
    running_fixture
    SimulationRun[1].update(turn: 119)
    previous = TurnInput.create(run_id: 1, number: 119, inputs: '{"spring":0}', opening: 12, inflow: 0,
                                delivered: 0, lost: 0, spilled: 0, closing: 12, shortage: 0, ledger: '[]')
    StorageState.create(turn_id: previous.id, node_key: 'cistern', opening: 12, closing: 12)
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    expect(last_response.status).to eq(201)
    expect(json['record']['number']).to eq(120)
    expect(SimulationRun[1].status).to eq('finished')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 2, inputs: '{"spring":10}')
    expect(last_response.status).to eq(409)
    expect(TurnInput.count).to eq(2)
  end

  it 'accepts explicit zero inflow and drains only existing storage' do
    running_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":0}')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('opening' => 12, 'inflow' => 0, 'delivered' => 8, 'lost' => 0, 'closing' => 4)
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 2, inputs: '{"spring":0}')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('opening' => 4, 'delivered' => 4, 'closing' => 0, 'shortage' => 8)
  end

  it 'accounts for a channel with complete configured loss' do
    fixture
    Channel[1].update(loss_pct: 100)
    Reservoir[1].update(initial_units: 0)
    Catalog.transaction { Scenario.start(id: 1, version: 1, title: 'Loss experiment') }
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1, inputs: '{"spring":10}')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('inflow' => 10, 'delivered' => 0, 'lost' => 10, 'spilled' => 0, 'closing' => 0, 'shortage' => 12)
  end

  it 'rejects a saved run from another network in the workspace reader' do
    running_fixture
    Network.create(name: 'Other town', description: '')
    get '/water_desk?network_id=2&run_id=1'
    expect(last_response.status).to eq(409)
  end

  it 'rejects a malformed turn query instead of silently choosing a turn' do
    running_fixture
    get '/water_desk?network_id=1&run_id=1&turn=one'
    expect(last_response.status).to eq(400)
  end
end
