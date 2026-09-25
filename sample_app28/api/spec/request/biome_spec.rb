# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Biome reproducible ecosystem experiments' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def body = JSON.parse(last_response.body)
  before { header 'CONTENT_TYPE', 'application/json' }
  let(:world) { World.create(name: 'Bottle island', description: 'A toy ecosystem', width: 2, height: 2) }
  let(:producer) { Species.create(world_id: world.id, name: 'Glowmoss', description: 'Fictional producer', kind: 'producer', habitats: '["meadow"]', asset_key: 'glowmoss') }
  let(:grazer) { Species.create(world_id: world.id, name: 'Seedhopper', description: 'Fictional grazer', kind: 'consumer', habitats: '["meadow"]', asset_key: 'seedhopper') }
  let(:predator) { Species.create(world_id: world.id, name: 'Velvetfox', description: 'Fictional predator', kind: 'consumer', habitats: '["meadow"]', asset_key: 'velvetfox') }
  let(:rules) { RuleRevision.create(world_id: world.id, title: 'Controlled rules', growth_pct: 0, birth_pct: 0, mortality_pct: 0, migration_pct: 0, capacity: 100) }

  def scenario_fixture
    FeedingRule.create(world_id: world.id, consumer_id: grazer.id, prey_id: producer.id, demand: 2)
    FeedingRule.create(world_id: world.id, consumer_id: predator.id, prey_id: grazer.id, demand: 1)
    cells_fixture
    Scenario.freeze(world_id: world.id, version: 1, rule_revision_id: rules.id, title: 'Frozen island')
  end

  def cells_fixture
    4.times { |i| HabitatCell.create(world_id: world.id, x: i % 2, y: i / 2, populations: { producer.id.to_s => 80, grazer.id.to_s => 8, predator.id.to_s => 2 }.to_json) }
  end

  def run_fixture
    RunFlow.start(scenario_id: scenario_fixture[:id], title: 'Control', seed: 1234)
  end

  def advance_fixture(run)
    current = Run[run[:id]]
    Catalog.transaction { RunFlow.advance(id: current.id, version: current.version, turn_number: current.current_turn) }
  end

  it 'boots empty without implicitly seeding worlds' do
    get '/observatory'
    expect(last_response.status).to eq(200)
    expect(body).to eq('worlds' => [], 'world' => nil)
  end

  it 'creates the complete bounded grid atomically' do
    post '/worlds', { name: 'New island', description: 'Small world', width: 3, height: 2 }.to_json
    expect(last_response.status).to eq(201)
    expect(World.count).to eq(1)
    expect(HabitatCell.count).to eq(6)
    expect(HabitatCell.select_map([:x, :y]).uniq.length).to eq(6)
  end

  it 'rejects unbounded grids before creating any cells' do
    post '/worlds', { name: 'Too large', description: 'Invalid', width: 7, height: 2 }.to_json
    expect(last_response.status).to eq(400)
    expect(World.count).to eq(0)
    expect(HabitatCell.count).to eq(0)
  end

  it 'updates world notes with PATCH' do
    patch "/worlds/#{world.id}", { version: 1, description: 'Edited notes' }.to_json
    expect(last_response.status).to eq(200)
    expect(world.refresh.description).to eq('Edited notes')
  end

  it 'updates a world title with PUT' do
    put "/worlds/#{world.id}", { version: 1, name: 'New title' }.to_json
    expect(last_response.status).to eq(200)
    expect(world.refresh.name).to eq('New title')
  end

  it 'preserves world dimensions after creation' do
    patch "/worlds/#{world.id}", { version: 1, width: 3 }.to_json
    expect(last_response.status).to eq(409)
    expect(world.refresh.width).to eq(2)
  end

  it 'supports legacy POST member updates' do
    post "/worlds/#{world.id}", { version: 1, name: 'Legacy title' }.to_json
    expect(last_response.status).to eq(200)
    expect(world.refresh.name).to eq('Legacy title')
  end

  it 'protects stale world edits' do
    patch "/worlds/#{world.id}", { version: 0, name: 'Stale title' }.to_json
    expect(last_response.status).to eq(409)
    expect(world.refresh.name).to eq('Bottle island')
  end

  it 'deletes an unused world and its grid' do
    HabitatCell.create(world_id: world.id, x: 0, y: 0)
    delete "/worlds/#{world.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(HabitatCell.count).to eq(0)
  end

  it 'protects worlds with ecosystem records' do
    producer
    delete "/worlds/#{world.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(World.count).to eq(1)
  end

  it 'rejects malformed JSON bodies' do
    post '/worlds', '[]'
    expect(last_response.status).to eq(400)
    expect(World.count).to eq(0)
  end

  it 'rejects non-JSON writes' do
    header 'CONTENT_TYPE', 'text/plain'
    post '/worlds', '{}'
    expect(last_response.status).to eq(400)
  end

  it 'paints habitat and initial counts with optimistic versions' do
    producer
    cell = HabitatCell.create(world_id: world.id, x: 0, y: 0)
    patch "/habitat_cells/#{cell.id}", { version: 1, habitat: 'woodland', populations: { producer.id.to_s => 15 }.to_json }.to_json
    expect(last_response.status).to eq(200)
    expect(cell.refresh.habitat).to eq('woodland')
    expect(world.refresh.version).to eq(2)
  end

  it 'rejects negative initial populations and foreign species' do
    cell = HabitatCell.create(world_id: world.id, x: 0, y: 0)
    patch "/habitat_cells/#{cell.id}", { version: 1, populations: { producer.id.to_s => -1 }.to_json }.to_json
    expect(last_response.status).to eq(400)
    patch "/habitat_cells/#{cell.id}", { version: 1, populations: '{"999":2}' }.to_json
    expect(last_response.status).to eq(400)
    expect(cell.refresh.populations).to eq('{}')
  end

  it 'requires suitable habitat capacity before freezing a scenario' do
    producer
    HabitatCell.create(world_id: world.id, x: 0, y: 0, habitat: 'stone', populations: { producer.id.to_s => 1 }.to_json)
    post '/actions', { action: 'freeze', world_id: world.id, version: 1, rule_revision_id: rules.id, title: 'Invalid habitat' }.to_json
    expect(last_response.status).to eq(409)
    expect(ScenarioSnapshot.count).to eq(0)
  end

  it 'requires a producer and a food rule for every consumer' do
    producer
    grazer
    post '/actions', { action: 'freeze', world_id: world.id, version: 1, rule_revision_id: rules.id, title: 'Missing food' }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('food rule')
  end

  it 'rejects feeding cycles before changing the food chain' do
    FeedingRule.create(world_id: world.id, consumer_id: grazer.id, prey_id: predator.id, demand: 1)
    post '/feeding_rules', { world_id: world.id, consumer_id: predator.id, prey_id: grazer.id, demand: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(FeedingRule.count).to eq(1)
  end

  it 'rejects producers as consumers and invalid food demand' do
    post '/feeding_rules', { world_id: world.id, consumer_id: producer.id, prey_id: grazer.id, demand: 1 }.to_json
    expect(last_response.status).to eq(400)
    post '/feeding_rules', { world_id: world.id, consumer_id: grazer.id, prey_id: producer.id, demand: 0 }.to_json
    expect(last_response.status).to eq(400)
  end

  it 'preserves rule revisions and rejects percentages outside bounds' do
    post '/rule_revisions', { world_id: world.id, title: 'Invalid', growth_pct: 101, birth_pct: 10, mortality_pct: 0, migration_pct: 0, capacity: 100 }.to_json
    expect(last_response.status).to eq(400)
    patch "/rule_revisions/#{rules.id}", { growth_pct: 10 }.to_json
    expect(last_response.status).to eq(405)
    expect(rules.refresh.growth_pct).to eq(0)
  end

  it 'pins the scenario even after the editable island changes' do
    scenario = scenario_fixture
    original = scenario[:manifest]
    cell = HabitatCell.first
    patch "/habitat_cells/#{cell.id}", { version: 1, populations: { producer.id.to_s => 30 }.to_json }.to_json
    expect(last_response.status).to eq(200)
    expect(ScenarioSnapshot[scenario[:id]].manifest).to eq(original)
    run = RunFlow.start(scenario_id: scenario[:id], title: 'Preserved start', seed: 9)
    state = JSON.parse(TurnState.where(run_id: run[:id]).first.state)
    expect(state[cell.id.to_s][producer.id.to_s]).to eq(80)
  end

  it 'rejects freezing from a stale world version' do
    scenario_fixture
    world.update(version: 2)
    post '/actions', { action: 'freeze', world_id: world.id, version: 1, rule_revision_id: rules.id, title: 'Stale' }.to_json
    expect(last_response.status).to eq(409)
    expect(ScenarioSnapshot.count).to eq(1)
  end

  it 'uses the documented feeding order and records exact deltas' do
    run = run_fixture
    cell = HabitatCell.first
    post '/actions', { action: 'advance', id: run[:id], version: 1, turn_number: 0 }.to_json
    expect(last_response.status).to eq(201)
    turn = TurnState.where(run_id: run[:id], number: 1).first
    state = JSON.parse(turn.state)[cell.id.to_s]
    expect(state).to eq(producer.id.to_s => 64, grazer.id.to_s => 6, predator.id.to_s => 2)
    events = PopulationEvent.where(turn_id: turn.id, cell_id: cell.id).all
    expect(events.select { |e| e.species_id == producer.id }.sum(&:delta)).to eq(-16)
    expect(events.select { |e| e.species_id == grazer.id }.sum(&:delta)).to eq(-2)
  end

  it 'rejects duplicate advances without extra states or events' do
    run = run_fixture
    advance_fixture(run)
    count = PopulationEvent.count
    post '/actions', { action: 'advance', id: run[:id], version: 1, turn_number: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(TurnState.count).to eq(2)
    expect(PopulationEvent.count).to eq(count)
  end

  it 'rejects a mismatched expected turn even with the current version' do
    run = run_fixture
    post '/actions', { action: 'advance', id: run[:id], version: 1, turn_number: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Run[run[:id]].current_turn).to eq(0)
  end

  it 'reproduces multiple seeded seasons including migration and rounding' do
    rules.update(growth_pct: 37, birth_pct: 23, mortality_pct: 11, migration_pct: 29)
    first = run_fixture
    second = RunFlow.start(scenario_id: first[:scenario_id], title: 'Repeat', seed: first[:seed])
    5.times do
      advance_fixture(first)
      advance_fixture(second)
    end
    expect(TurnState.where(run_id: first[:id]).order(:number).select_map(:fingerprint)).to eq(TurnState.where(run_id: second[:id]).order(:number).select_map(:fingerprint))
  end

  it 'keeps every population nonnegative and within frozen capacity over long runs' do
    rules.update(growth_pct: 100, birth_pct: 100, mortality_pct: 0, migration_pct: 100)
    run = run_fixture
    12.times { advance_fixture(run) }
    values = TurnState.all.flat_map { |turn| JSON.parse(turn.state).values.flat_map(&:values) }
    expect(values.all? { |value| value.is_a?(Integer) && value.between?(0, 100) }).to eq(true)
  end

  it 'branches from an exact historical state and seed without changing the parent' do
    parent = run_fixture
    2.times { advance_fixture(parent) }
    original = TurnState.where(run_id: parent[:id], number: 1).first
    post '/actions', { action: 'branch', id: parent[:id], version: 3, turn_number: 1, title: 'Branch one' }.to_json
    expect(last_response.status).to eq(201)
    child = Run[body['record']['id']]
    expect(child.values.slice(:parent_id, :branch_turn, :seed)).to eq(parent_id: parent[:id], branch_turn: 1, seed: 1234)
    expect(TurnState.where(run_id: child.id).first.state).to eq(original.state)
    expect(Run[parent[:id]].current_turn).to eq(2)
    advance_fixture(child.values)
    expect(TurnState.where(run_id: child.id, number: 2).first.fingerprint).to eq(TurnState.where(run_id: parent[:id], number: 2).first.fingerprint)
  end

  it 'rejects a branch point outside recorded parent history' do
    parent = run_fixture
    post '/actions', { action: 'branch', id: parent[:id], version: 1, turn_number: 12, title: 'Impossible branch' }.to_json
    expect(last_response.status).to eq(404)
    expect(Run.count).to eq(1)
  end

  it 'queues a shortage for one future season and produces divergence' do
    parent = run_fixture
    child = RunFlow.branch(id: parent[:id], version: 1, turn_number: 0, title: 'Food shortage')
    post '/actions', { action: 'intervene', id: child[:id], version: 1, kind: 'shortage', value: 10, reason: 'Only ten percent of producer food remains.' }.to_json
    expect(last_response.status).to eq(201)
    expect(body['record']['turn_number']).to eq(1)
    expect(TurnState.where(run_id: child[:id]).first.fingerprint).to eq(TurnState.where(run_id: parent[:id]).first.fingerprint)
    advance_fixture(parent)
    advance_fixture(child)
    expect(TurnState.where(run_id: child[:id], number: 1).first.fingerprint).not_to eq(TurnState.where(run_id: parent[:id], number: 1).first.fingerprint)
    expect(Intervention.count).to eq(1)
  end

  it 'rejects negative interventions without changing the run version or queue' do
    run = run_fixture
    post '/actions',
         { action: 'intervene', id: run[:id], version: 1, kind: 'population', cell_id: HabitatCell.first.id, species_id: producer.id, value: -2,
           reason: 'Invalid population' }.to_json
    expect(last_response.status).to eq(400)
    expect(Intervention.count).to eq(0)
    expect(Run[run[:id]].version).to eq(1)
  end

  it 'applies an absolute population intervention before growth and feeding' do
    run = run_fixture
    cell = HabitatCell.first
    post '/actions',
         { action: 'intervene', id: run[:id], version: 1, kind: 'population', cell_id: cell.id, species_id: producer.id, value: 0, reason: 'Remove food in one cell.' }.to_json
    expect(last_response.status).to eq(201)
    advance_fixture(run)
    expect(JSON.parse(TurnState.where(run_id: run[:id], number: 1).first.state)[cell.id.to_s].values).to eq([0, 0, 0])
  end

  it 'protects immutable states from PATCH routes' do
    run_fixture
    patch "/turn_states/#{TurnState.first.id}", { state: '{}' }.to_json
    expect(last_response.status).to eq(405)
  end

  it 'protects scenario history from DELETE routes' do
    run_fixture
    delete "/scenario_snapshots/#{ScenarioSnapshot.first.id}", '{}'
    expect(last_response.status).to eq(405)
  end

  it 'groups comparison series by exact scenario and seed' do
    run = run_fixture
    same = RunFlow.start(scenario_id: run[:scenario_id], title: 'Same conditions', seed: 1234)
    different = RunFlow.start(scenario_id: run[:scenario_id], title: 'Different seed', seed: 99)
    get '/observatory', world_id: world.id, run_id: run[:id]
    expect(last_response.status).to eq(200)
    expect(body['comparable'].map { |r| r['id'] }).to eq([run[:id], same[:id]])
    expect(body['series'].map { |r| r['run_id'] }).not_to include(different[:id])
  end

  it 'loads persisted run history and bounded resource pages' do
    run = run_fixture
    advance_fixture(run)
    get '/observatory', world_id: world.id, run_id: run[:id]
    expect(body['turns'].map { |t| t['number'] }).to eq([0, 1])
    expect(body['events'].length).to eq(8)
    get '/turn_states', limit: 1, offset: 1
    expect(body['records'].length).to eq(1)
    expect(body['total']).to eq(2)
  end
end
