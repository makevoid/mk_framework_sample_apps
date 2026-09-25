# frozen_string_literal: true

require_relative '../spec_helper'
require_relative '../../db/seeds'
RSpec.describe 'Gridlight daily energy HTTP contract' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(SampleApp33::ROOT, 'config.ru'))
  def json = JSON.parse(last_response.body)
  before { header 'CONTENT_TYPE', 'application/json' }

  def fixture
    neighborhood = Neighborhood.create(name: 'Test block', description: '')
    revision = ScenarioRevision.create(neighborhood_id: neighborhood.id, title: 'Test day', description: '')
    generator = Generator.create(revision_id: revision.id, key: 'sun', name: 'Roof', kind: 'solar')
    SupplyProfile.create(generator_id: generator.id, units: JSON.generate([10] + Array.new(23, 0)))
    Load.create(revision_id: revision.id, key: 'homes', name: 'Homes', kind: 'fixed', priority: 10, units: JSON.generate([4, 5] + Array.new(22, 0)), description: '')
    BatteryDefinition.create(revision_id: revision.id, name: 'Shared battery', capacity: 10, initial_units: 0, charge_limit: 10, discharge_limit: 10,
                             charge_efficiency: 80, discharge_efficiency: 80)
    DispatchPolicy.create(revision_id: revision.id, minimum_reserve: 0, notes: '')
    revision
  end

  def frozen_fixture
    revision = fixture
    Catalog.transaction { Scenario.start(id: revision.id, version: revision.version, title: 'Frozen test day') }
  end

  def task_fixture
    fixture
    SupplyProfile[1].update(units: JSON.generate([0, 3, 3] + Array.new(21, 0)))
    Load[1].update(units: JSON.generate(Array.new(24, 0)))
    load = Load.create(revision_id: 1, key: 'studio', name: 'Studio', kind: 'flexible', priority: 50, units: nil, description: '')
    TaskWindow.create(load_id: load.id, earliest: 1, latest: 2, scheduled_start: 1, energy_units: 6)
  end

  it 'boots with an empty workspace and no automatic seed' do
    get '/energy_desk'
    expect(last_response.status).to eq(200)
    expect(json['neighborhood']).to be_nil
    expect(json['neighborhoods']).to eq([])
    expect(SimulationRun.count).to eq(0)
  end

  it 'creates a neighborhood with the latest published framework' do
    post '/neighborhoods', JSON.generate(name: 'A new block', description: 'Fictional energy experiment')
    expect(last_response.status).to eq(201)
    expect(json).to include('name' => 'A new block', 'version' => 1)
    expect(Gem.loaded_specs.fetch('mk_framework').version.to_s).to eq('0.2.5')
  end

  it 'updates a load with PATCH and advances its scenario version' do
    fixture
    patch '/loads/1', JSON.generate(name: 'Updated homes', priority: 20, version: 1)
    expect(last_response.status).to eq(200)
    expect(Load[1].name).to eq('Updated homes')
    expect(JSON.parse(Load[1].units)[0]).to eq(4)
    expect(ScenarioRevision[1].version).to eq(2)
  end

  it 'updates a generator with PUT and rejects a nonobject body' do
    fixture
    put '/generators/1', JSON.generate(name: 'Renamed roof', version: 1)
    expect(last_response.status).to eq(200)
    put '/generators/1', '[]'
    expect(last_response.status).to eq(400)
    expect(Generator[1].name).to eq('Renamed roof')
  end

  it 'retains legacy POST updates' do
    fixture
    post '/loads/1', JSON.generate(name: 'Legacy load edit', version: 1)
    expect(last_response.status).to eq(200)
    expect(Load[1].name).to eq('Legacy load edit')
  end

  it 'removes an unused neighborhood with DELETE' do
    Neighborhood.create(name: 'Unused', description: '')
    delete '/neighborhoods/1', JSON.generate(version: 1)
    expect(last_response.status).to eq(200)
    expect(json).to eq('deleted' => true)
    expect(Neighborhood.count).to eq(0)
  end

  it 'retains legacy POST deletion for unused records' do
    Neighborhood.create(name: 'Unused', description: '')
    post '/neighborhoods/1/delete', JSON.generate(version: 1)
    expect(last_response.status).to eq(200)
    expect(Neighborhood.count).to eq(0)
  end

  it 'rejects stale configuration writes without advancing versions' do
    fixture
    patch '/loads/1', JSON.generate(priority: 1, version: 99)
    expect(last_response.status).to eq(409)
    expect(Load[1].priority).to eq(10)
    expect(ScenarioRevision[1].version).to eq(1)
  end

  it 'keeps source identities fixed across updates' do
    fixture
    patch '/generators/1', JSON.generate(key: 'changed', version: 1)
    expect(last_response.status).to eq(409)
    expect(Generator[1].key).to eq('sun')
  end

  it 'paginates configuration records' do
    fixture
    get '/loads?limit=1&offset=1'
    expect(last_response.status).to eq(200)
    expect(json).to include('records' => [], 'total' => 1)
  end

  it 'rejects invalid pagination' do
    get '/loads?limit=-1'
    expect(last_response.status).to eq(400)
  end

  it 'requires exactly 24 hourly profile values' do
    fixture
    patch '/supply_profiles/1', JSON.generate(units: '[1,2]', version: 1)
    expect(last_response.status).to eq(400)
    expect(JSON.parse(SupplyProfile[1].units).length).to eq(24)
  end

  it 'rejects negative generation without rewriting the profile' do
    fixture
    patch '/supply_profiles/1', JSON.generate(units: JSON.generate([-1] + Array.new(23, 0)), version: 1)
    expect(last_response.status).to eq(400)
    expect(JSON.parse(SupplyProfile[1].units)[0]).to eq(10)
  end

  it 'rejects fractional fixed demand' do
    fixture
    patch '/loads/1', JSON.generate(units: JSON.generate([1.5] + Array.new(23, 0)), version: 1)
    expect(last_response.status).to eq(400)
    expect(JSON.parse(Load[1].units)[0]).to eq(4)
  end

  it 'rejects nonarray generation profiles' do
    fixture
    patch '/supply_profiles/1', JSON.generate(units: '{"0":10}', version: 1)
    expect(last_response.status).to eq(400)
    expect(SupplyProfile[1].version).to eq(1)
  end

  it 'prevents task windows on fixed loads' do
    fixture
    post '/task_windows', JSON.generate(load_id: 1, earliest: 9, latest: 21, scheduled_start: 11, energy_units: 6)
    expect(last_response.status).to eq(409)
    expect(TaskWindow.count).to eq(0)
  end

  it 'rejects a scheduled start outside the task window' do
    task_fixture
    patch '/task_windows/1', JSON.generate(scheduled_start: 3, version: 1)
    expect(last_response.status).to eq(400)
    expect(TaskWindow[1].scheduled_start).to eq(1)
  end

  it 'rejects zero conversion efficiency' do
    fixture
    patch '/battery_definitions/1', JSON.generate(charge_efficiency: 0, version: 1)
    expect(last_response.status).to eq(400)
    expect(BatteryDefinition[1].charge_efficiency).to eq(80)
  end

  it 'rejects initial storage above capacity' do
    fixture
    patch '/battery_definitions/1', JSON.generate(initial_units: 11, version: 1)
    expect(last_response.status).to eq(400)
    expect(BatteryDefinition[1].initial_units).to eq(0)
  end

  it 'rejects a reserve above battery capacity' do
    fixture
    patch '/dispatch_policies/1', JSON.generate(minimum_reserve: 11, version: 1)
    expect(last_response.status).to eq(400)
    expect(DispatchPolicy[1].minimum_reserve).to eq(0)
  end

  it 'protects an existing reserve when reducing battery capacity' do
    fixture
    DispatchPolicy[1].update(minimum_reserve: 8)
    patch '/battery_definitions/1', JSON.generate(capacity: 5, version: 1)
    expect(last_response.status).to eq(409)
    expect(BatteryDefinition[1].capacity).to eq(10)
  end

  it 'rejects an override above the hourly battery limit' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 1, mode: 'discharge', units: 11)
    expect(last_response.status).to eq(409)
    expect(BatterySchedule.count).to eq(0)
  end

  it 'cannot configure simultaneous charge and discharge' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 1, mode: 'charge_discharge', units: 1)
    expect(last_response.status).to eq(400)
    expect(BatterySchedule.count).to eq(0)
  end

  it 'requires zero units for an idle override' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 1, mode: 'idle', units: 1)
    expect(last_response.status).to eq(400)
    expect(BatterySchedule.count).to eq(0)
  end

  it 'requires complete scenario configuration before freezing a day' do
    Neighborhood.create(name: 'Empty block', description: '')
    ScenarioRevision.create(neighborhood_id: 1, title: 'Empty day', description: '')
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Incomplete')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('generator', 'load', 'battery', 'policy')
    expect(SimulationRun.count).to eq(0)
  end

  it 'requires a window for every flexible load' do
    fixture
    Load.create(revision_id: 1, key: 'studio', name: 'Studio', kind: 'flexible', priority: 50, units: nil, description: '')
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Missing window')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('task window')
    expect(SimulationRun.count).to eq(0)
  end

  it 'rejects an impossible future battery withdrawal before creating a run' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 1, mode: 'discharge', units: 5)
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Impossible future withdrawal')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('Hour 01', 'stored energy')
    expect(SimulationRun.count).to eq(0)
    expect(IntervalState.count).to eq(0)
  end

  it 'rejects a charge override with insufficient generation after loads' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 1, mode: 'charge', units: 2)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Impossible charge')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('Hour 01', 'surplus generation')
    expect(SimulationRun.count).to eq(0)
  end

  it 'rejects a charge override that would overfill storage' do
    fixture
    BatteryDefinition[1].update(initial_units: 10)
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 0, mode: 'charge', units: 2)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Overfilled')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('capacity')
    expect(SimulationRun.count).to eq(0)
  end

  it 'freezes the complete inputs without implicitly resolving intervals' do
    fixture
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Preserved day')
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('status' => 'running', 'interval' => 0, 'version' => 1)
    expect(JSON.parse(json['record']['manifest'])['policy']).to eq('priority-supply-first-v1')
    expect(IntervalState.count).to eq(0)
  end

  it 'accounts for charging, discharging and whole-unit losses exactly' do
    frozen_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('number' => 0, 'opening' => 0, 'generation' => 10, 'delivered' => 4, 'charge_input' => 6, 'charged' => 4, 'loss' => 2, 'closing' => 4)
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 2)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('number' => 1, 'opening' => 4, 'generation' => 0, 'delivered' => 3, 'discharged' => 4, 'discharge_output' => 3, 'loss' => 1, 'closing' => 0,
                                      'fixed_unmet' => 2)
    expect(IntervalState.count).to eq(2)
    expect(EnergyLedgerEntry.count).to eq(4)
  end

  it 'resolves the remaining day once and rejects a repeated stale request' do
    frozen_fixture
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('status' => 'finished', 'interval' => 24, 'version' => 25)
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    expect(last_response.status).to eq(409)
    expect(IntervalState.count).to eq(24)
    expect(DB[:interval_states].sum(:delivered)).to eq(7)
    expect(DB[:interval_states].sum(:loss)).to eq(3)
  end

  it 'never charges and discharges in the same resolved interval' do
    frozen_fixture
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(IntervalState.all.none? { |row| row.charge_input.positive? && row.discharged.positive? }).to eq(true)
    expect(IntervalState.all.all? { |row| row.opening + row.generation == row.delivered + row.loss + row.curtailment + row.closing }).to eq(true)
  end

  it 'keeps automatic charging idle when rounding would store no unit' do
    fixture
    SupplyProfile[1].update(units: JSON.generate([5] + Array.new(23, 0)))
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'One unit surplus')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('mode' => 'idle', 'charge_input' => 0, 'loss' => 0, 'curtailment' => 1, 'closing' => 0)
  end

  it 'respects reserve and avoids a useless automatic withdrawal below one output unit' do
    fixture
    SupplyProfile[1].update(units: JSON.generate(Array.new(24, 0)))
    BatteryDefinition[1].update(initial_units: 4)
    DispatchPolicy[1].update(minimum_reserve: 3)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Reserve floor')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('mode' => 'idle', 'discharged' => 0, 'loss' => 0, 'closing' => 4, 'fixed_unmet' => 4)
  end

  it 'uses stable load keys to break equal-priority ties' do
    fixture
    SupplyProfile[1].update(units: JSON.generate([2] + Array.new(23, 0)))
    Load.create(revision_id: 1, key: 'alpha', name: 'First by key', kind: 'fixed', priority: 10, units: JSON.generate([4] + Array.new(23, 0)), description: '')
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Stable priority')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(DB[:energy_ledger_entries][kind: 'load', key: 'alpha'][:delivered]).to eq(2)
    expect(DB[:energy_ledger_entries][kind: 'load', key: 'homes'][:delivered]).to eq(0)
  end

  it 'carries flexible progress only inside its window and completes it once' do
    task_fixture
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Task progress')
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    states = TaskState.order(:interval_id).all
    expect(states[0].values).to include(status: 'deferred', delivered: 0, remaining: 6)
    expect(states[1].values).to include(status: 'working', delivered: 3, remaining: 3)
    expect(states[2].values).to include(status: 'completed', delivered: 3, remaining: 0)
    expect(states[3].values).to include(status: 'completed', delivered: 0, remaining: 0)
    expect(DB[:interval_states].sum(:task_unmet)).to eq(0)
    expect(DB[:task_states].sum(:delivered)).to eq(6)
  end

  it 'counts expired flexible energy once at its deadline without later completion' do
    task_fixture
    SupplyProfile[1].update(units: JSON.generate([0, 2] + Array.new(22, 0)))
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Expired task')
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(DB[:interval_states].sum(:task_unmet)).to eq(4)
    expect(DB[:interval_states][number: 2][:task_unmet]).to eq(4)
    expect(DB[:interval_states][number: 3][:task_unmet]).to eq(0)
    expect(TaskState.order(:interval_id).last.values).to include(status: 'expired', delivered: 0, remaining: 4)
  end

  it 'preserves frozen profiles after editing the working scenario' do
    run = frozen_fixture
    original = run[:manifest]
    patch '/supply_profiles/1', JSON.generate(units: JSON.generate(Array.new(24, 0)), version: 1)
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']['generation']).to eq(10)
    expect(SimulationRun[1].manifest).to eq(original)
  end

  it 'branches the original frozen setup and initial storage rather than the edited draft' do
    frozen_fixture
    patch '/battery_definitions/1', JSON.generate(initial_units: 9, version: 1)
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    post '/actions', JSON.generate(action: 'branch', id: 1, title: 'An original-input branch')
    expect(last_response.status).to eq(201)
    expect(json['record']['parent_run_id']).to eq(1)
    expect(DB[:battery_definitions][revision_id: 2][:initial_units]).to eq(0)
    expect(DB[:generators][revision_id: 2][:key]).to eq('sun')
    expect(DB[:loads][revision_id: 2][:key]).to eq('homes')
  end

  it 'rejects mutation of preserved run history' do
    frozen_fixture
    patch '/simulation_runs/1', JSON.generate(title: 'Rewrite the past', version: 1)
    expect(last_response.status).to eq(405)
    expect(SimulationRun[1].title).to eq('Frozen test day')
  end

  it 'protects generator profiles from deletion and rolls back the parent version' do
    fixture
    delete '/generators/1', JSON.generate(version: 1)
    expect(last_response.status).to eq(409)
    expect(Generator.count).to eq(1)
    expect(ScenarioRevision[1].version).to eq(1)
  end

  it 'rejects a run selection from a different neighborhood' do
    frozen_fixture
    Neighborhood.create(name: 'Other block', description: '')
    get '/energy_desk?neighborhood_id=2&run_id=1'
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('this neighborhood')
  end

  it 'shows only resolved hours when selecting a run interval' do
    frozen_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    get '/energy_desk?neighborhood_id=1&run_id=1&interval=0'
    expect(last_response.status).to eq(200)
    expect(json['selected_interval']['generation']).to eq(10)
    expect(json['ledger'].length).to eq(2)
    get '/energy_desk?neighborhood_id=1&run_id=1&interval=1'
    expect(last_response.status).to eq(400)
  end

  it 'marks unequal resolved horizons as an unmatched comparison' do
    frozen_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Unresolved same inputs')
    get '/energy_desk?neighborhood_id=1&run_id=1&compare_id=2'
    expect(last_response.status).to eq(200)
    expect(json['comparison']).to include('same_supply' => true, 'same_horizon' => false, 'same_inputs' => false)
  end

  it 'marks changed generation profiles as unmatched even with the same horizon' do
    frozen_fixture
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    patch '/supply_profiles/1', JSON.generate(units: JSON.generate(Array.new(24, 2)), version: 1)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Changed supply')
    post '/actions', JSON.generate(action: 'advance', id: 2, version: 1)
    get '/energy_desk?neighborhood_id=1&run_id=1&compare_id=2'
    expect(last_response.status).to eq(200)
    expect(json['comparison']).to include('same_supply' => false, 'same_horizon' => true, 'same_inputs' => false)
  end

  it 'replays the fictional day with the flexible task in sunshine and retains the baseline' do
    Seeds.run
    original = SimulationRun[1].manifest
    post '/actions', JSON.generate(action: 'branch', id: 1, title: 'A sunny studio')
    task = TaskWindow[load_id: Load[revision_id: 2, key: 'studio'].id]
    patch "/task_windows/#{task.id}", JSON.generate(scheduled_start: 11, version: 1)
    post '/actions', JSON.generate(action: 'start', id: 2, version: ScenarioRevision[2].version, title: 'Studio in sunshine')
    post '/actions', JSON.generate(action: 'resolve_day', id: 2, version: 1)
    get '/energy_desk?neighborhood_id=1&run_id=2&compare_id=1'
    expect(last_response.status).to eq(200)
    expect(json['comparison']['same_inputs']).to eq(true)
    expect(json['comparison']['first']).to include('generation' => 138, 'delivered' => 70, 'loss' => 9, 'curtailment' => 63, 'fixed_unmet' => 10, 'task_unmet' => 0)
    expect(json['comparison']['second']).to include('generation' => 138, 'delivered' => 58, 'loss' => 9, 'curtailment' => 75, 'fixed_unmet' => 10, 'task_unmet' => 12)
    expect(SimulationRun[1].manifest).to eq(original)
  end

  it 'honors an explicit idle override and curtails surplus instead of charging' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 0, mode: 'idle', units: 0)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Idle at midnight')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('mode' => 'idle', 'delivered' => 4, 'charge_input' => 0, 'discharged' => 0, 'curtailment' => 6, 'closing' => 0)
    expect(json['record']['explanation']).to include('Manual idle')
  end

  it 'honors an exact manual charge with explicit conversion loss' do
    fixture
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 0, mode: 'charge', units: 5)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Five gross charging units')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('mode' => 'charge', 'charge_input' => 5, 'charged' => 4, 'discharged' => 0, 'loss' => 1, 'curtailment' => 1, 'closing' => 4)
  end

  it 'explains unused manual discharge as curtailment without charging in the same hour' do
    fixture
    BatteryDefinition[1].update(initial_units: 10)
    post '/battery_schedules', JSON.generate(revision_id: 1, interval: 0, mode: 'discharge', units: 2)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 2, title: 'Deliberate discharge')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('mode' => 'discharge', 'charge_input' => 0, 'discharged' => 2, 'discharge_output' => 1, 'loss' => 1, 'curtailment' => 7, 'closing' => 8)
  end

  it 'bounds automatic charging by the remaining storage capacity after rounding' do
    fixture
    BatteryDefinition[1].update(capacity: 3)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Small battery')
    post '/actions', JSON.generate(action: 'advance', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    expect(json['record']).to include('charge_input' => 4, 'charged' => 3, 'loss' => 1, 'curtailment' => 2, 'closing' => 3)
  end

  it 'rejects starting a run from a stale configuration version' do
    fixture
    patch '/loads/1', JSON.generate(name: 'A newer load name', version: 1)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Stale scenario')
    expect(last_response.status).to eq(409)
    expect(SimulationRun.count).to eq(0)
    expect(IntervalState.count).to eq(0)
  end

  it 'defers a task until its scheduled start even when its broader window is already open' do
    task_fixture
    SupplyProfile[1].update(units: JSON.generate([0, 10] + Array.new(22, 0)))
    TaskWindow[1].update(scheduled_start: 2)
    post '/actions', JSON.generate(action: 'start', id: 1, version: 1, title: 'Later scheduled start')
    post '/actions', JSON.generate(action: 'resolve_day', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    states = TaskState.order(:interval_id).all
    expect(states[1].values).to include(status: 'deferred', delivered: 0, remaining: 6)
    expect(states[2].values).to include(status: 'completed', delivered: 6, remaining: 0)
    expect(DB[:interval_states].sum(:task_unmet)).to eq(0)
  end
end
