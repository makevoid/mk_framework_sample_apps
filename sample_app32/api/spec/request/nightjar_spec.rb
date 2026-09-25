# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Nightjar field atlas HTTP contract' do
  include Rack::Test::Methods
  def png_fixture = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aWQAAAABJRU5ErkJggg=='
  def app = Rack::Builder.parse_file(File.join(SampleApp32::ROOT, 'config.ru'))
  def json = JSON.parse(last_response.body)
  before { header 'CONTENT_TYPE', 'application/json' }

  def fixture
    project = Project.create(name: 'Test marsh', description: '')
    site = Site.create(project_id: project.id, name: 'Reed pool', habitat: 'marsh', x: 35, y: 50, description: '')
    Site.create(project_id: project.id, name: 'Woodland', habitat: 'woodland', x: 75, y: 25, description: '')
    protocol = SurveyProtocol.create(project_id: project.id, name: 'Fixed birds', survey_method: 'fixed', target_group: 'birds', description: '')
    visit = Visit.create(project_id: project.id, kind: 'survey', protocol_id: protocol.id, site_id: site.id, title: 'Dawn watch', date: '2026-04-18', season: 'spring',
                         start_minute: 330, end_minute: 390, notes: '', location_manifest: Visits.locations(site_id: site.id))
    EffortRecord.create(visit_id: visit.id, active_minutes: 30, observer_count: 2, distance_m: 0, weather: 'clear', covered_sites: '[1]', notes: '')
    fixture_records(project, visit, site)
  end

  def fixture_records(project, visit, site)
    TaxonLabel.create(project_id: project.id, common_name: 'Nightjar', latin_name: '', group: 'birds', asset_key: 'nightjar', notes: '')
    TaxonLabel.create(project_id: project.id, common_name: 'Tawny owl', latin_name: '', group: 'birds', asset_key: 'tawny-owl', notes: '')
    first = Encounter.create(visit_id: visit.id, site_id: site.id, title: 'First report', occurred_minute: 340, count: 2, notes: 'Uncertain silhouettes.')
    second = Encounter.create(visit_id: visit.id, site_id: site.id, title: 'Second report', occurred_minute: 341, count: 2, notes: 'Possibly the same pair.')
    Photo.create(encounter_id: first.id, caption: 'Generated demo illustration.', source_type: 'generated', asset_key: 'nightjar-flight', content_type: 'image/webp')
    Photo.create(encounter_id: second.id, caption: 'Generated demo illustration.', source_type: 'generated', asset_key: 'nightjar', content_type: 'image/webp')
    IdentificationProposal.create(encounter_id: first.id, taxon_id: 1, confidence: 'possible', rationale: 'First possible label.')
    IdentificationProposal.create(encounter_id: first.id, taxon_id: 2, confidence: 'possible', rationale: 'An alternative label.')
    IdentificationProposal.create(encounter_id: second.id, taxon_id: 1, confidence: 'likely', rationale: 'The second report suggests nightjar.')
    ReviewDecision.create(encounter_id: second.id, proposal_id: 3, outcome: 'accept', reviewer: 'Test reviewer', rationale: 'Accepted for the test fixture.',
                          evidence_fingerprint: Evidence.fingerprint(second.values))
    [project, visit, first, second]
  end

  def accepted_fixture
    result = fixture
    ReviewDecision.create(encounter_id: 1, proposal_id: 1, outcome: 'accept', reviewer: 'Test reviewer', rationale: 'Accepted source one.',
                          evidence_fingerprint: Evidence.fingerprint(Encounter[1].values))
    result
  end

  def summary_fixture
    accepted_fixture
    Catalog.transaction { Summaries.preserve(id: 1, version: Project[1].version, protocol_id: 1, year: 2026, season: 'spring', title: 'Original summary') }
  end

  it 'boots empty without implicit surveys or seed data' do
    get '/field_atlas'
    expect(last_response.status).to eq(200)
    expect(json).to eq('projects' => [], 'project' => nil)
  end

  it 'creates a project through the latest published framework' do
    post '/projects', JSON.generate(name: 'New field group', description: 'Fictional project')
    expect(last_response.status).to eq(201)
    expect(json).to include('name' => 'New field group', 'version' => 1)
    expect(Gem.loaded_specs.fetch('mk_framework').version.to_s).to eq('0.2.5')
  end

  it 'updates a site with PATCH and advances the project version' do
    fixture
    patch '/sites/1', JSON.generate(name: 'Reedwater', x: 40, version: 1)
    expect(last_response.status).to eq(200)
    expect(Site[1].name).to eq('Reedwater')
    expect(Project[1].version).to eq(2)
  end

  it 'updates a site with PUT and rejects a nonobject body' do
    fixture
    put '/sites/1', JSON.generate(name: 'New site name', version: 1)
    expect(last_response.status).to eq(200)
    put '/sites/1', '[]'
    expect(last_response.status).to eq(400)
    expect(Site[1].name).to eq('New site name')
  end

  it 'retains legacy POST member updates' do
    fixture
    post '/sites/1', JSON.generate(name: 'Legacy edit', version: 1)
    expect(last_response.status).to eq(200)
    expect(Site[1].name).to eq('Legacy edit')
  end

  it 'deletes an unused project through DELETE' do
    Project.create(name: 'Unused', description: '')
    delete '/projects/1', JSON.generate(version: 1)
    expect(last_response.status).to eq(200)
    expect(json).to eq('deleted' => true)
  end

  it 'rejects stale encounter updates while preserving the count' do
    fixture
    patch '/encounters/1', JSON.generate(count: 7, version: 99)
    expect(last_response.status).to eq(409)
    expect(Encounter[1][:count]).to eq(2)
  end

  it 'paginates source records' do
    fixture
    get '/encounters?limit=1&offset=1'
    expect(last_response.status).to eq(200)
    expect(json['total']).to eq(2)
    expect(json['records'][0]['title']).to eq('Second report')
  end

  it 'rejects an invalid page size' do
    get '/visits?limit=-1'
    expect(last_response.status).to eq(400)
  end

  it 'rejects an encounter at the exclusive visit end' do
    fixture
    post '/encounters', JSON.generate(visit_id: 1, site_id: 1, title: 'Too late', occurred_minute: 390, count: 1)
    expect(last_response.status).to eq(400)
    expect(Encounter.count).to eq(2)
  end

  it 'rejects shrinking a visit around an existing encounter' do
    fixture
    patch '/visits/1', JSON.generate(start_minute: 350, end_minute: 390, version: 1)
    expect(last_response.status).to eq(400)
    expect(Visit[1].start_minute).to eq(330)
  end

  it 'rejects effort longer than the visit interval' do
    fixture
    patch '/effort_records/1', JSON.generate(active_minutes: 61, version: 1)
    expect(last_response.status).to eq(400)
    expect(EffortRecord[1].active_minutes).to eq(30)
  end

  it 'rejects a nonexistent calendar date' do
    fixture
    patch '/visits/1', JSON.generate(date: '2026-02-30', version: 1)
    expect(last_response.status).to eq(400)
    expect(Visit[1].date).to eq('2026-04-18')
  end

  it 'keeps visit location scope fixed after creation' do
    fixture
    patch '/visits/1', JSON.generate(site_id: 2, version: 1)
    expect(last_response.status).to eq(409)
    expect(Visit[1].site_id).to eq(1)
  end

  it 'rejects an encounter outside preserved visit locations' do
    fixture
    post '/encounters', JSON.generate(visit_id: 1, site_id: 2, title: 'Wrong place', occurred_minute: 350, count: 1)
    expect(last_response.status).to eq(409)
    expect(Encounter.count).to eq(2)
  end

  it 'preserves a route visit location list after the route changes' do
    fixture
    RouteDefinition.create(project_id: 1, name: 'Loop', site_ids: '[1,2]', description: '')
    SurveyProtocol.create(project_id: 1, name: 'Walking', survey_method: 'route', target_group: 'all', description: '')
    post '/visits',
         JSON.generate(project_id: 1, protocol_id: 2, route_id: 1, site_id: nil, kind: 'survey', title: 'Walk', date: '2026-04-20', season: 'spring', start_minute: 400,
                       end_minute: 450)
    expect(last_response.status).to eq(201)
    preserved = json['location_manifest']
    patch '/route_definitions/1', JSON.generate(site_ids: '[2,1]', version: 1)
    expect(last_response.status).to eq(200)
    expect(Visit[2].location_manifest).to eq(preserved)
  end

  it 'requires route effort to name the actual sites covered' do
    fixture
    RouteDefinition.create(project_id: 1, name: 'Loop', site_ids: '[1,2]', description: '')
    SurveyProtocol.create(project_id: 1, name: 'Walking', survey_method: 'route', target_group: 'all', description: '')
    post '/visits',
         JSON.generate(project_id: 1, protocol_id: 2, route_id: 1, kind: 'survey', title: 'Walk', date: '2026-04-20', season: 'spring', start_minute: 400, end_minute: 450)
    post '/effort_records', JSON.generate(visit_id: 2, active_minutes: 30, observer_count: 1, distance_m: 500, weather: 'clear')
    expect(last_response.status).to eq(400)
    expect(EffortRecord.count).to eq(1)
  end

  it 'records partial route coverage without inferring all route sites were surveyed' do
    fixture
    RouteDefinition.create(project_id: 1, name: 'Loop', site_ids: '[1,2]', description: '')
    SurveyProtocol.create(project_id: 1, name: 'Walking', survey_method: 'route', target_group: 'all', description: '')
    post '/visits',
         JSON.generate(project_id: 1, protocol_id: 2, route_id: 1, kind: 'survey', title: 'Walk', date: '2026-04-20', season: 'spring', start_minute: 400, end_minute: 450)
    post '/effort_records', JSON.generate(visit_id: 2, active_minutes: 30, observer_count: 1, distance_m: 500, covered_sites: '[1]', weather: 'clear')
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: Project[1].version, protocol_id: 2, year: 2026, season: 'spring', title: 'Partial walk')
    expect(last_response.status).to eq(201)
    report = JSON.parse(json['record']['manifest'])['summary']
    expect(report['sites'].map { |row| row['site']['id'] }).to eq([1])
    expect(report['totals']['individuals']).to be_nil
  end

  it 'keeps a missing count distinct from an explicit zero in summaries' do
    fixture
    patch '/encounters/1', JSON.generate(count: nil, version: 1)
    patch '/encounters/2', JSON.generate(count: 0, version: 1)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: Project[1].version, protocol_id: 1, year: 2026, season: 'spring', title: 'Unknown and zero')
    expect(last_response.status).to eq(201)
    totals = JSON.parse(json['record']['manifest'])['summary']['totals']
    expect(totals).to include('individuals' => 0, 'unknown_count_records' => 1, 'zero_count_records' => 1, 'known_count_records' => 1)
  end

  it 'keeps all-unknown counts null instead of producing a false zero' do
    fixture
    Encounter[1].update(count: nil)
    Encounter[2].update(count: nil)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: 1, protocol_id: 1, year: 2026, season: 'spring', title: 'Unknown counts')
    expect(last_response.status).to eq(201)
    totals = JSON.parse(json['record']['manifest'])['summary']['totals']
    expect(totals['individuals']).to be_nil
    expect(totals['unknown_count_records']).to eq(2)
  end

  it 'retains competing identification proposals after a review' do
    fixture
    post '/actions', JSON.generate(action: 'decide', id: 1, version: 1, project_version: 1, outcome: 'accept', proposal_id: 1,
                                   evidence_fingerprint: Evidence.fingerprint(Encounter[1].values), reviewer: 'Mara',
                                   rationale: 'Prefer the first candidate after reviewing the notes.')
    expect(last_response.status).to eq(201)
    get '/field_atlas?project_id=1&visit_id=1&encounter_id=1'
    expect(json['detail']['taxon']['common_name']).to eq('Nightjar')
    expect(json['detail']['proposals'].length).to eq(2)
    expect(IdentificationProposal.count).to eq(3)
  end

  it 'records an unresolved decision while preserving the earlier accepted review' do
    accepted_fixture
    post '/actions', JSON.generate(action: 'decide', id: 1, version: 1, project_version: 1, outcome: 'unresolved', proposal_id: nil,
                                   evidence_fingerprint: Evidence.fingerprint(Encounter[1].values), reviewer: 'Mara',
                                   rationale: 'The evidence remains ambiguous.')
    expect(last_response.status).to eq(201)
    get '/field_atlas?project_id=1&visit_id=1&encounter_id=1'
    expect(json['detail']['taxon']).to be_nil
    expect(json['detail']['decisions'].length).to eq(2)
  end

  it 'rejects a proposal from another encounter during review' do
    fixture
    post '/actions', JSON.generate(action: 'decide', id: 1, version: 1, project_version: 1, outcome: 'accept', proposal_id: 3,
                                   evidence_fingerprint: Evidence.fingerprint(Encounter[1].values), reviewer: 'Mara',
                                   rationale: 'Wrong source.')
    expect(last_response.status).to eq(409)
    expect(ReviewDecision.count).to eq(1)
  end

  it 'rejects a stale evidence review without appending a decision' do
    fixture
    fingerprint = Evidence.fingerprint(Encounter[1].values)
    patch '/encounters/1', JSON.generate(notes: 'Changed source note', version: 1)
    post '/actions', JSON.generate(action: 'decide', id: 1, version: 2, project_version: Project[1].version, outcome: 'accept', proposal_id: 1,
                                   evidence_fingerprint: fingerprint, reviewer: 'Mara', rationale: 'Based on an old note.')
    expect(last_response.status).to eq(409)
    expect(ReviewDecision.count).to eq(1)
  end

  it 'marks a previous identification stale after the source note changes' do
    accepted_fixture
    patch '/encounters/1', JSON.generate(notes: 'A newly clarified silhouette.', version: 1)
    get '/field_atlas?project_id=1&visit_id=1&encounter_id=1'
    expect(last_response.status).to eq(200)
    expect(json['detail']['stale']).to eq(true)
    expect(json['detail']['taxon']).to be_nil
    expect(json['detail']['decisions'].length).to eq(1)
  end

  it 'uploads an image without exposing the binary in metadata and invalidates an old review' do
    accepted_fixture
    post '/photos', JSON.generate(encounter_id: 1, caption: 'A new source image', data: "data:image/png;base64,#{png_fixture}")
    expect(last_response.status).to eq(201)
    expect(json['source_type']).to eq('upload')
    expect(json).not_to have_key('data')
    get '/photo_files/3'
    expect(last_response.status).to eq(200)
    expect(last_response.headers['content-type']).to eq('image/png')
    expect(last_response.headers['x-content-type-options']).to eq('nosniff')
    expect(last_response.body.b).to eq(Base64.strict_decode64(png_fixture))
    get '/field_atlas?project_id=1&visit_id=1&encounter_id=1'
    expect(json['detail']['stale']).to eq(true)
    expect(json['detail']['photos'].length).to eq(2)
  end

  it 'rejects an image whose MIME type disagrees with its bytes' do
    fixture
    post '/photos', JSON.generate(encounter_id: 1, caption: 'Wrong type', data: "data:image/webp;base64,#{png_fixture}")
    expect(last_response.status).to eq(400)
    expect(Photo.count).to eq(2)
  end

  it 'keeps photographs append-only' do
    fixture
    delete '/photos/1', JSON.generate(version: 1)
    expect(last_response.status).to eq(405)
    expect(Photo.count).to eq(2)
  end

  it 'combines duplicate reports once without removing either source or photograph' do
    accepted_fixture
    post '/actions',
         JSON.generate(action: 'combine', id: 1, version: 1, project_version: 1, members: '[1,2]', canonical_encounter_id: 2, reason: 'The notes describe the same pair.')
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: Project[1].version, protocol_id: 1, year: 2026, season: 'spring', title: 'Deduplicated')
    expect(last_response.status).to eq(201)
    report = JSON.parse(json['record']['manifest'])['summary']
    expect(report['totals']).to include('records' => 1, 'individuals' => 2)
    expect(report['duplicate_reports_excluded']).to eq(1)
    expect(Encounter.count).to eq(2)
    expect(Photo.count).to eq(2)
    expect(DuplicateMember.count).to eq(2)
  end

  it 'rejects a second overlapping duplicate group' do
    fixture
    post '/actions', JSON.generate(action: 'combine', id: 1, version: 1, project_version: 1, members: '[1,2]', canonical_encounter_id: 2, reason: 'Same pair.')
    post '/actions',
         JSON.generate(action: 'combine', id: 1, version: 2, project_version: Project[1].version, members: '[1,2]', canonical_encounter_id: 1, reason: 'Repeated decision.')
    expect(last_response.status).to eq(409)
    expect(DuplicateGroup.count).to eq(1)
  end

  it 'rejects duplicate reports from different visits' do
    fixture
    visit = Visit.create(project_id: 1, kind: 'casual', site_id: 1, title: 'Other visit', date: '2026-04-19', season: 'spring', start_minute: 330, end_minute: 390, notes: '',
                         location_manifest: Visits.locations(site_id: 1))
    encounter = Encounter.create(visit_id: visit.id, site_id: 1, title: 'Other encounter', occurred_minute: 340, count: 2, notes: '')
    post '/actions',
         JSON.generate(action: 'combine', id: 1, version: 1, project_version: 1, members: JSON.generate([1, encounter.id]), canonical_encounter_id: 1,
                       reason: 'Not the same visit.')
    expect(last_response.status).to eq(409)
    expect(DuplicateGroup.count).to eq(0)
  end

  it 'reverses a duplicate decision and restores independent contributions' do
    accepted_fixture
    post '/actions', JSON.generate(action: 'combine', id: 1, version: 1, project_version: 1, members: '[1,2]', canonical_encounter_id: 2, reason: 'Initially considered the same.')
    post '/actions', JSON.generate(action: 'reverse', id: 1, version: 1)
    expect(last_response.status).to eq(201)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: Project[1].version, protocol_id: 1, year: 2026, season: 'spring', title: 'Separate reports')
    report = JSON.parse(json['record']['manifest'])['summary']
    expect(report['totals']['individuals']).to eq(4)
    expect(DuplicateGroup[1].status).to eq('reversed')
    expect(DuplicateMember.count).to eq(2)
  end

  it 'protects a source record referenced by evidence' do
    fixture
    delete '/encounters/1', JSON.generate(version: 1)
    expect(last_response.status).to eq(409)
    expect(Encounter.count).to eq(2)
    expect(Project[1].version).to eq(1)
  end

  it 'requires survey effort before preserving a matching summary' do
    fixture
    EffortRecord[1].destroy
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: 1, protocol_id: 1, year: 2026, season: 'spring', title: 'Missing effort')
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('Record survey effort')
    expect(SummarySnapshot.count).to eq(0)
  end

  it 'preserves earlier effort while a corrected summary records the new duration' do
    original = summary_fixture
    patch '/effort_records/1', JSON.generate(active_minutes: 40, version: 1)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: Project[1].version, protocol_id: 1, year: 2026, season: 'spring', title: 'Corrected effort')
    expect(last_response.status).to eq(201)
    expect(JSON.parse(json['record']['manifest'])['summary']).to include('active_minutes' => 40, 'observer_minutes' => 80)
    expect(SummarySnapshot[1].manifest).to eq(original[:manifest])
    expect(JSON.parse(SummarySnapshot[1].manifest)['summary']['active_minutes']).to eq(30)
  end

  it 'keeps effort correction independent of accepted identification evidence' do
    accepted_fixture
    patch '/effort_records/1', JSON.generate(active_minutes: 40, version: 1)
    get '/field_atlas?project_id=1&visit_id=1&encounter_id=1'
    expect(last_response.status).to eq(200)
    expect(json['detail']['stale']).to eq(false)
    expect(json['detail']['taxon']['common_name']).to eq('Nightjar')
  end

  it 'excludes casual records from standardized summaries' do
    fixture
    visit = Visit.create(project_id: 1, kind: 'casual', site_id: 1, title: 'Chance visit', date: '2026-04-20', season: 'spring', start_minute: 330, end_minute: 390, notes: '',
                         location_manifest: Visits.locations(site_id: 1))
    Encounter.create(visit_id: visit.id, site_id: 1, title: 'Casual flock', occurred_minute: 340, count: 100, notes: '')
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: 1, protocol_id: 1, year: 2026, season: 'spring', title: 'Standardized only')
    expect(last_response.status).to eq(201)
    report = JSON.parse(json['record']['manifest'])['summary']
    expect(report['visits']).to eq(1)
    expect(report['totals']['individuals']).to eq(4)
  end

  it 'rejects comparisons across different protocol identities' do
    summary_fixture
    protocol = SurveyProtocol.create(project_id: 1, name: 'Different protocol', survey_method: 'fixed', target_group: 'birds', description: '')
    SummarySnapshot.create(project_id: 1, protocol_id: protocol.id, year: 2026, season: 'spring', title: 'Incompatible', manifest: '{}', fingerprint: 'test')
    get '/field_atlas?project_id=1&snapshot_id=1&compare_id=2'
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('exact protocol')
  end

  it 'compares preserved summaries from the same protocol with effort visible' do
    summary_fixture
    patch '/effort_records/1', JSON.generate(active_minutes: 40, version: 1)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: Project[1].version, protocol_id: 1, year: 2026, season: 'spring', title: 'New effort')
    get '/field_atlas?project_id=1&snapshot_id=2&compare_id=1'
    expect(last_response.status).to eq(200)
    expect(json['comparison']['first_data']['summary']['active_minutes']).to eq(40)
    expect(json['comparison']['second_data']['summary']['active_minutes']).to eq(30)
  end

  it 'keeps summary snapshots immutable through member writes' do
    summary_fixture
    patch '/summary_snapshots/1', JSON.generate(title: 'Rewritten', version: 1)
    expect(last_response.status).to eq(405)
    expect(SummarySnapshot[1].title).to eq('Original summary')
  end

  it 'rejects a casual visit carrying a standardized protocol' do
    fixture
    post '/visits', JSON.generate(project_id: 1, protocol_id: 1, site_id: 1, kind: 'casual', title: 'Chance visit',
                                  date: '2026-04-20', season: 'spring', start_minute: 400, end_minute: 450)
    expect(last_response.status).to eq(400)
    expect(Visit.count).to eq(1)
  end

  it 'rejects a route visit under a fixed-point protocol' do
    fixture
    RouteDefinition.create(project_id: 1, name: 'Loop', site_ids: '[1,2]', description: '')
    post '/visits', JSON.generate(project_id: 1, protocol_id: 1, route_id: 1, kind: 'survey', title: 'Walk',
                                  date: '2026-04-20', season: 'spring', start_minute: 400, end_minute: 450)
    expect(last_response.status).to eq(409)
    expect(Visit.count).to eq(1)
  end

  it 'rejects a mammal proposal under a bird survey protocol' do
    fixture
    TaxonLabel.create(project_id: 1, common_name: 'Fox', latin_name: '', group: 'mammals', asset_key: 'fox', notes: '')
    post '/identification_proposals', JSON.generate(encounter_id: 1, taxon_id: 3, confidence: 'possible', rationale: 'Wrong target group.')
    expect(last_response.status).to eq(409)
    expect(IdentificationProposal.count).to eq(3)
  end

  it 'requires the canonical duplicate record to belong to the selected sources' do
    fixture
    post '/actions', JSON.generate(action: 'combine', id: 1, version: 1, project_version: 1, members: '[1,2]', canonical_encounter_id: 99, reason: 'Invalid canonical.')
    expect(last_response.status).to eq(400)
    expect(DuplicateGroup.count).to eq(0)
    expect(DuplicateMember.count).to eq(0)
  end

  it 'rejects a duplicate decision after another project write' do
    fixture
    patch '/encounters/1', JSON.generate(notes: 'New evidence.', version: 1)
    post '/actions', JSON.generate(action: 'combine', id: 1, version: 1, project_version: 1, members: '[1,2]', canonical_encounter_id: 2, reason: 'Stale decision.')
    expect(last_response.status).to eq(409)
    expect(DuplicateGroup.count).to eq(0)
    expect(Visit[1].version).to eq(1)
  end

  it 'rejects negative and fractional counts without changing the source' do
    fixture
    patch '/encounters/1', JSON.generate(count: -1, version: 1)
    expect(last_response.status).to eq(400)
    patch '/encounters/1', JSON.generate(count: 1.5, version: 1)
    expect(last_response.status).to eq(400)
    expect(Encounter[1][:count]).to eq(2)
    expect(Encounter[1].version).to eq(1)
  end

  it 'rejects a summary requested with stale project state' do
    fixture
    patch '/effort_records/1', JSON.generate(active_minutes: 40, version: 1)
    post '/actions', JSON.generate(action: 'summarize', id: 1, version: 1, protocol_id: 1, year: 2026, season: 'spring', title: 'Stale summary')
    expect(last_response.status).to eq(409)
    expect(SummarySnapshot.count).to eq(0)
  end

  it 'rejects an encounter outside the explicitly covered part of a route' do
    fixture
    RouteDefinition.create(project_id: 1, name: 'Loop', site_ids: '[1,2]', description: '')
    SurveyProtocol.create(project_id: 1, name: 'Walking', survey_method: 'route', target_group: 'all', description: '')
    post '/visits', JSON.generate(project_id: 1, protocol_id: 2, route_id: 1, kind: 'survey', title: 'Walk',
                                  date: '2026-04-20', season: 'spring', start_minute: 400, end_minute: 450)
    post '/effort_records', JSON.generate(visit_id: 2, active_minutes: 30, observer_count: 1, distance_m: 500, covered_sites: '[1]', weather: 'clear')
    post '/encounters', JSON.generate(visit_id: 2, site_id: 2, title: 'Unsurveyed site', occurred_minute: 410, count: 1)
    expect(last_response.status).to eq(409)
    expect(Encounter.count).to eq(2)
  end

  it 'rejects coverage corrections that would exclude recorded encounter sites' do
    fixture
    RouteDefinition.create(project_id: 1, name: 'Loop', site_ids: '[1,2]', description: '')
    SurveyProtocol.create(project_id: 1, name: 'Walking', survey_method: 'route', target_group: 'all', description: '')
    post '/visits', JSON.generate(project_id: 1, protocol_id: 2, route_id: 1, kind: 'survey', title: 'Walk',
                                  date: '2026-04-20', season: 'spring', start_minute: 400, end_minute: 450)
    post '/effort_records', JSON.generate(visit_id: 2, active_minutes: 30, observer_count: 1, distance_m: 500, covered_sites: '[1,2]', weather: 'clear')
    post '/encounters', JSON.generate(visit_id: 2, site_id: 2, title: 'Woodland record', occurred_minute: 410, count: 1)
    patch '/effort_records/2', JSON.generate(covered_sites: '[1]', version: 1)
    expect(last_response.status).to eq(409)
    expect(EffortRecord[2].covered_sites).to eq('[1,2]')
    expect(EffortRecord[2].version).to eq(1)
  end

  it 'rejects atlas selection from a different project' do
    fixture
    Project.create(name: 'Another group', description: '')
    get '/field_atlas?project_id=2&visit_id=1'
    expect(last_response.status).to eq(409)
    expect(json['error']).to include('this project')
  end
end
