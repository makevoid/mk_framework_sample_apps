# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Plotshare connected allocations and shared water' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def body = JSON.parse(last_response.body)
  before { header 'CONTENT_TYPE', 'application/json' }
  let(:garden) { Garden.create(name: 'Common Patch', description: 'A fictional shared garden', width: 2, height: 2) }
  let(:cells) { 4.times.map { |i| BedCell.create(garden_id: garden.id, x: i % 2, y: i / 2) } }
  let(:season) { Season.create(garden_id: garden.id, year: 2025, name: 'First growing season') }
  let(:household) { Household.create(garden_id: garden.id, name: 'Olive and Sam', description: 'Fictional household', color: 'sage') }
  let(:other) { Household.create(garden_id: garden.id, name: 'Jun and Remy', description: 'Another household', color: 'clay') }
  let(:application) { Application.create(season_id: season.id, household_id: household.id, min_cells: 2, max_cells: 3, notes: 'A connected patch.') }
  let(:draft) { AllocationDraft.create(season_id: season.id, name: 'First layout', explanation: 'A reviewed local allocation.') }
  let(:family) { CropFamily.create(garden_id: garden.id, name: 'Leafy greens', asset_key: 'leafy', notes: 'Fictional crop grouping') }
  let(:alternative) { CropFamily.create(garden_id: garden.id, name: 'Legumes', asset_key: 'legumes', notes: 'Another crop grouping') }

  def assignment_fixture
    application
    PlotAssignment.create(draft_id: draft.id, household_id: household.id, title: 'North patch', cells: cells.first(2).map(&:id).to_json)
  end

  def published_fixture
    assignment = assignment_fixture
    PlantingPlan.create(assignment_id: assignment.id, family_id: family.id, notes: 'First season crops.')
    Catalog.transaction { Publication.publish(id: draft.id, version: 1, garden_version: garden.version, title: 'First publication') }
    assignment
  end

  def quota_fixture
    assignment = published_fixture
    quota = WaterQuota.create(season_id: season.id, week: 18, budget_liters: 1000)
    [quota, assignment]
  end

  def reservation_fixture
    quota, assignment = quota_fixture
    Catalog.transaction { Water.reserve(id: quota.id, version: 1, assignment_id: assignment.id, liters: 600, notes: 'Weekly reserve') }
  end

  def next_assignment_fixture
    published_fixture
    next_season = Season.create(garden_id: garden.id, year: 2026, name: 'Next growing season')
    Application.create(season_id: next_season.id, household_id: household.id, min_cells: 2, max_cells: 3, notes: 'Return to the garden.')
    next_draft = AllocationDraft.create(season_id: next_season.id, name: 'Next layout', explanation: 'Compare crop history.')
    PlotAssignment.create(draft_id: next_draft.id, household_id: household.id, title: 'Same patch', cells: cells.first(2).map(&:id).to_json)
  end

  it 'boots empty without seeding gardens' do
    get '/garden_desk'
    expect(last_response.status).to eq(200)
    expect(body).to eq('gardens' => [], 'garden' => nil)
  end

  it 'creates a complete rectangular garden grid' do
    post '/gardens', { name: 'New patch', description: 'A new fictional garden', width: 3, height: 2 }.to_json
    expect(last_response.status).to eq(201)
    expect(Garden.count).to eq(1)
    expect(BedCell.count).to eq(6)
  end

  it 'rejects oversized garden grids before persistence' do
    post '/gardens', { name: 'Too large', description: 'Invalid grid', width: 9, height: 2 }.to_json
    expect(last_response.status).to eq(400)
    expect(Garden.count).to eq(0)
  end

  it 'updates garden notes with PATCH' do
    patch "/gardens/#{garden.id}", { version: 1, description: 'Revised scope' }.to_json
    expect(last_response.status).to eq(200)
    expect(garden.refresh.description).to eq('Revised scope')
  end

  it 'updates garden names with PUT and preserves malformed-body failures' do
    put "/gardens/#{garden.id}", { version: 1, name: 'Renamed patch' }.to_json
    expect(last_response.status).to eq(200)
    put "/gardens/#{garden.id}", '[]'
    expect(last_response.status).to eq(400)
    expect(garden.refresh.name).to eq('Renamed patch')
  end

  it 'retains the legacy POST update route' do
    post "/gardens/#{garden.id}", { version: 1, name: 'Legacy patch' }.to_json
    expect(last_response.status).to eq(200)
    expect(garden.refresh.name).to eq('Legacy patch')
  end

  it 'rejects stale garden edits' do
    patch "/gardens/#{garden.id}", { version: 0, name: 'Stale edit' }.to_json
    expect(last_response.status).to eq(409)
    expect(garden.refresh.name).to eq('Common Patch')
  end

  it 'deletes an unused garden and its bed cells' do
    cells
    delete "/gardens/#{garden.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(BedCell.count).to eq(0)
  end

  it 'protects gardens with seasonal records' do
    season
    delete "/gardens/#{garden.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Garden.count).to eq(1)
  end

  it 'records requests and allows clearing a preferred neighbor' do
    application.update(preferred_household_id: other.id)
    patch "/applications/#{application.id}", { version: 1, preferred_household_id: nil }.to_json
    expect(last_response.status).to eq(200)
    expect(application.refresh.preferred_household_id).to be_nil
  end

  it 'rejects inverted requested plot sizes' do
    post '/applications', { season_id: season.id, household_id: household.id, min_cells: 4, max_cells: 2, notes: 'Invalid request' }.to_json
    expect(last_response.status).to eq(400)
    expect(Application.count).to eq(0)
  end

  it 'creates a connected draft plot through JSON' do
    application
    post '/plot_assignments', { draft_id: draft.id, household_id: household.id, title: 'North bed', cells: cells.first(2).map(&:id).to_json }.to_json
    expect(last_response.status).to eq(201)
    expect(PlotAssignment.count).to eq(1)
  end

  it 'rejects overlapping plots without adding an assignment' do
    assignment = assignment_fixture
    Application.create(season_id: season.id, household_id: other.id, min_cells: 1, max_cells: 2, notes: 'Other request')
    post '/plot_assignments', { draft_id: draft.id, household_id: other.id, title: 'Overlapping bed', cells: assignment.cells }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('overlap')
    expect(PlotAssignment.count).to eq(1)
  end

  it 'rejects diagonal-only disconnected plots' do
    application
    post '/plot_assignments', { draft_id: draft.id, household_id: household.id, title: 'Disconnected', cells: [cells[0].id, cells[3].id].to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('connected')
  end

  it 'rejects shared paths as assigned beds' do
    application
    cells[1].update(kind: 'path')
    post '/plot_assignments', { draft_id: draft.id, household_id: household.id, title: 'Path plot', cells: cells.first(2).map(&:id).to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(PlotAssignment.count).to eq(0)
  end

  it 'rejects duplicate cell IDs' do
    application
    post '/plot_assignments', { draft_id: draft.id, household_id: household.id, title: 'Repeated cell', cells: [cells[0].id, cells[0].id].to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(PlotAssignment.count).to eq(0)
  end

  it 'rejects plots for households without an application' do
    post '/plot_assignments', { draft_id: draft.id, household_id: household.id, title: 'No request', cells: cells.first(2).map(&:id).to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('application')
  end

  it 'requires every plot to have a planting plan at publication' do
    assignment_fixture
    post '/actions', { action: 'publish', id: draft.id, version: 1, garden_version: 1, title: 'Incomplete' }.to_json
    expect(last_response.status).to eq(409)
    expect(AllocationSnapshot.count).to eq(0)
    expect(season.refresh.status).to eq('planning')
  end

  it 'rechecks minimum requested size before publication' do
    assignment = assignment_fixture
    assignment.update(cells: [cells[0].id].to_json)
    PlantingPlan.create(assignment_id: assignment.id, family_id: family.id, notes: 'Crops')
    post '/actions', { action: 'publish', id: draft.id, version: 1, garden_version: 1, title: 'Too small' }.to_json
    expect(last_response.status).to eq(409)
    expect(AllocationSnapshot.count).to eq(0)
  end

  it 'publishes all checked plots and freezes their complete record' do
    assignment = assignment_fixture
    PlantingPlan.create(assignment_id: assignment.id, family_id: family.id, notes: 'Crops')
    post '/actions', { action: 'publish', id: draft.id, version: 1, garden_version: 1, title: 'Garden published' }.to_json
    expect(last_response.status).to eq(201)
    expect(season.refresh.status).to eq('published')
    snapshot = JSON.parse(AllocationSnapshot.first.manifest)
    expect(snapshot['plots'][0]['family']['name']).to eq('Leafy greens')
    expect(snapshot['cells'].length).to eq(4)
  end

  it 'rejects duplicate publication without changing history' do
    published_fixture
    original = AllocationSnapshot.first.manifest
    post '/actions', { action: 'publish', id: draft.id, version: 1, garden_version: 2, title: 'Duplicate' }.to_json
    expect(last_response.status).to eq(409)
    expect(AllocationSnapshot.count).to eq(1)
    expect(AllocationSnapshot.first.manifest).to eq(original)
  end

  it 'rejects publication after a concurrent garden edit' do
    assignment = assignment_fixture
    PlantingPlan.create(assignment_id: assignment.id, family_id: family.id, notes: 'Crops')
    garden.update(version: 2)
    post '/actions', { action: 'publish', id: draft.id, version: 1, garden_version: 1, title: 'Stale publication' }.to_json
    expect(last_response.status).to eq(409)
    expect(AllocationSnapshot.count).to eq(0)
  end

  it 'locks assignments in a published season' do
    assignment = published_fixture
    patch "/plot_assignments/#{assignment.id}", { version: 1, title: 'Rewrite history' }.to_json
    expect(last_response.status).to eq(409)
    expect(assignment.refresh.title).to eq('North patch')
  end

  it 'blocks a configured incompatible crop succession' do
    assignment = next_assignment_fixture
    RotationRule.create(garden_id: garden.id, from_family_id: family.id, to_family_id: family.id, severity: 'block', reason: 'No repeated leafy family.')
    post '/planting_plans', { assignment_id: assignment.id, family_id: family.id, notes: 'Repeated crop' }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('Crop-history conflict')
    expect(PlantingPlan.count).to eq(1)
  end

  it 'accepts an alternative crop family on the same historical cells' do
    assignment = next_assignment_fixture
    RotationRule.create(garden_id: garden.id, from_family_id: family.id, to_family_id: family.id, severity: 'block', reason: 'No repeat.')
    post '/planting_plans', { assignment_id: assignment.id, family_id: alternative.id, notes: 'A different grouping.' }.to_json
    expect(last_response.status).to eq(201)
    expect(PlantingPlan.count).to eq(2)
  end

  it 'requires an acknowledgement for a warning-only rotation rule' do
    assignment = next_assignment_fixture
    RotationRule.create(garden_id: garden.id, from_family_id: family.id, to_family_id: alternative.id, severity: 'warn', reason: 'Review this local transition.')
    post '/planting_plans', { assignment_id: assignment.id, family_id: alternative.id, notes: 'No acknowledgement.' }.to_json
    expect(last_response.status).to eq(409)
    post '/planting_plans', { assignment_id: assignment.id, family_id: alternative.id, notes: 'Reviewed plan', warning_ack: 'The coordinator reviewed the fictional rule.' }.to_json
    expect(last_response.status).to eq(201)
  end

  it 'keeps published crop names stable after later catalog edits' do
    published_fixture
    original = AllocationSnapshot.first.manifest
    patch "/crop_families/#{family.id}", { version: 1, name: 'Renamed future grouping' }.to_json
    expect(last_response.status).to eq(200)
    expect(AllocationSnapshot.first.manifest).to eq(original)
  end

  it 'reserves water only for a published plot' do
    quota, assignment = quota_fixture
    post '/actions', { action: 'reserve', id: quota.id, version: 1, assignment_id: assignment.id, liters: 600, notes: 'Weekly allotment' }.to_json
    expect(last_response.status).to eq(201)
    expect(Water.summary(quota.values)[:available]).to eq(400)
  end

  it 'rejects a water reservation before publishing' do
    assignment = assignment_fixture
    quota = WaterQuota.create(season_id: season.id, week: 18, budget_liters: 1000)
    post '/actions', { action: 'reserve', id: quota.id, version: 1, assignment_id: assignment.id, liters: 200, notes: 'Premature reserve' }.to_json
    expect(last_response.status).to eq(409)
    expect(WaterReservation.count).to eq(0)
  end

  it 'rejects a request above the remaining weekly water budget' do
    reservation = reservation_fixture
    quota = WaterQuota[reservation[:quota_id]]
    post '/actions', { action: 'reserve', id: quota.id, version: quota.version, assignment_id: reservation[:assignment_id], liters: 500, notes: 'Too much water' }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('400 liters')
    expect(WaterReservation.count).to eq(1)
  end

  it 'records usage without returning consumed water to the shared pool' do
    reservation = reservation_fixture
    post '/actions', { action: 'use', id: reservation[:id], version: 1, liters: 200, notes: 'Manual weekly use' }.to_json
    expect(last_response.status).to eq(201)
    summary = Water.summary(WaterQuota[reservation[:quota_id]].values)
    expect(summary.slice(:used, :held, :available)).to eq(used: 200, held: 400, available: 400)
  end

  it 'releases only unused reserved water into the available budget' do
    reservation = reservation_fixture
    Water.record('use', id: reservation[:id], version: 1, liters: 200, notes: 'Used portion')
    post '/actions', { action: 'release', id: reservation[:id], version: 2, liters: 100, notes: 'Unused portion released' }.to_json
    expect(last_response.status).to eq(201)
    summary = Water.summary(WaterQuota[reservation[:quota_id]].values)
    expect(summary.slice(:used, :held, :released, :available)).to eq(used: 200, held: 300, released: 100, available: 500)
  end

  it 'rejects a release larger than the unused reservation' do
    reservation = reservation_fixture
    Water.record('use', id: reservation[:id], version: 1, liters: 500, notes: 'Already used')
    post '/actions', { action: 'release', id: reservation[:id], version: 2, liters: 101, notes: 'Cannot release consumed water' }.to_json
    expect(last_response.status).to eq(409)
    expect(UsageEntry.count).to eq(1)
  end

  it 'rejects duplicate water usage through optimistic versions' do
    reservation = reservation_fixture
    Water.record('use', id: reservation[:id], version: 1, liters: 100, notes: 'Original use')
    post '/actions', { action: 'use', id: reservation[:id], version: 1, liters: 100, notes: 'Duplicate retry' }.to_json
    expect(last_response.status).to eq(409)
    expect(UsageEntry.count).to eq(1)
  end

  it 'prevents lowering a weekly quota below used and held water' do
    reservation = reservation_fixture
    quota = WaterQuota[reservation[:quota_id]]
    patch "/water_quotas/#{quota.id}", { version: quota.version, budget_liters: 599 }.to_json
    expect(last_response.status).to eq(409)
    expect(quota.refresh.budget_liters).to eq(1000)
  end

  it 'keeps water reservations and usage immutable outside explicit actions' do
    reservation = reservation_fixture
    patch "/water_reservations/#{reservation[:id]}", { liters: 1 }.to_json
    expect(last_response.status).to eq(405)
    expect(WaterReservation[reservation[:id]].liters).to eq(600)
  end

  it 'reads selected season details and bounded record pages' do
    published_fixture
    get '/garden_desk', garden_id: garden.id, season_id: season.id
    expect(last_response.status).to eq(200)
    expect(body['snapshots'].length).to eq(1)
    expect(body['review']['errors']).to eq([])
    get '/bed_cells', limit: 2, offset: 1
    expect(body['records'].length).to eq(2)
    expect(body['total']).to eq(4)
  end
end
