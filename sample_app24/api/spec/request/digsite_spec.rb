# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Digsite field evidence' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def body = JSON.parse(last_response.body)
  let(:site) { Site.create(name: 'Test terrace', description: 'Fictional site') }
  let(:trench) { Trench.create(site_id: site.id, name: 'A', x: 10, y: 10, width: 30, height: 30) }
  let(:upper) { Context.create(trench_id: trench.id, name: 'Cover', kind: 'deposit', description: 'Loose silt', dating: 'Unknown') }
  let(:middle) { Context.create(trench_id: trench.id, name: 'Surface', kind: 'structure', description: 'Packed earth', dating: 'Unknown') }
  let(:lower) { Context.create(trench_id: trench.id, name: 'Gravel', kind: 'natural', description: 'Rounded gravel', dating: 'Unknown') }
  before { header 'CONTENT_TYPE', 'application/json' }

  it 'boots an empty workspace without seeding' do
    get '/workspace'
    expect(last_response.status).to eq(200)
    expect(body).to eq('sites' => [], 'site' => nil)
  end

  it 'creates a bounded trench through the public API' do
    post '/trenches', { site_id: site.id, name: 'North', x: 5, y: 7, width: 12, height: 15 }.to_json
    expect(last_response.status).to eq(201)
    expect(body).to include('width' => 12.0, 'name' => 'North')
    expect(Trench.count).to eq(1)
  end

  it 'rejects an out-of-bounds trench without writing it' do
    post '/trenches', { site_id: site.id, name: 'Outside', x: 95, y: 7, width: 12, height: 15 }.to_json
    expect(last_response.status).to eq(400)
    expect(Trench.count).to eq(0)
  end

  it 'records an initial context revision' do
    post '/contexts', { trench_id: trench.id, name: 'Cover', kind: 'deposit', description: 'Silt', dating: 'Uncertain' }.to_json
    expect(last_response.status).to eq(201)
    expect(ContextRevision.first.values).to include(context_id: body['id'], number: 1, description: 'Silt')
  end

  it 'appends a PATCH revision while preserving the original observation' do
    Catalog.revision(upper.values, 'Initial')
    patch "/contexts/#{upper.id}", { description: 'Silt with ash', version: 1, reason: 'Closer section inspection' }.to_json
    expect(last_response.status).to eq(200)
    expect(body).to include('description' => 'Silt with ash', 'version' => 2)
    expect(ContextRevision.order(:id).select_map(:description)).to eq(['Loose silt', 'Silt with ash'])
  end

  it 'updates through PUT and rejects a malformed subsequent body' do
    put "/contexts/#{upper.id}", { dating: 'Possibly later', version: 1, reason: 'Comparison' }.to_json
    expect(last_response.status).to eq(200)
    expect(upper.refresh.dating).to eq('Possibly later')
    put "/contexts/#{upper.id}", '[]'
    expect(last_response.status).to eq(400)
    expect(upper.refresh.dating).to eq('Possibly later')
  end

  it 'retains the legacy POST context update' do
    post "/contexts/#{upper.id}", { dating: 'Undated', version: 1, reason: 'Withdraw estimate' }.to_json
    expect(last_response.status).to eq(200)
    expect(upper.refresh.version).to eq(2)
  end

  it 'rejects stale context edits without another revision' do
    patch "/contexts/#{upper.id}", { description: 'New', version: 0, reason: 'Stale field sheet' }.to_json
    expect(last_response.status).to eq(409)
    expect(upper.refresh.description).to eq('Loose silt')
    expect(ContextRevision.count).to eq(0)
  end

  it 'deletes an empty trench with DELETE' do
    delete "/trenches/#{trench.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(Trench.count).to eq(0)
  end

  it 'protects a trench with observation history' do
    upper
    delete "/trenches/#{trench.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Trench.count).to eq(1)
  end

  it 'rejects a three-context cycle and retains the existing graph' do
    Link.create(site_id: site.id, upper_id: upper.id, lower_id: middle.id, notes: 'Observed')
    Link.create(site_id: site.id, upper_id: middle.id, lower_id: lower.id, notes: 'Observed')
    post '/actions', { action: 'link', site_id: site.id, upper_id: lower.id, lower_id: upper.id, notes: 'Contradictory' }.to_json
    expect(last_response.status).to eq(409)
    expect(body.to_s).to include('cycle')
    expect(Link.count).to eq(2)
    get '/workspace', site_id: site.id
    expect(body['graph']['groups'].map { |group| group['level'] }).to eq([0, 1, 2])
  end

  it 'rejects a self relationship' do
    post '/actions', { action: 'link', site_id: site.id, upper_id: upper.id, lower_id: upper.id, notes: 'Impossible' }.to_json
    expect(last_response.status).to eq(409)
    expect(Link.count).to eq(0)
  end

  it 'keeps an invalid equivalence pending and records no review' do
    Link.create(site_id: site.id, upper_id: upper.id, lower_id: middle.id, notes: 'Observed')
    Link.create(site_id: site.id, upper_id: middle.id, lower_id: lower.id, notes: 'Observed')
    proposal = EquivalenceProposal.create(site_id: site.id, left_id: upper.id, right_id: lower.id, reason: 'Similar colour')
    post '/actions', { action: 'review_equivalence', id: proposal.id, decision: 'accepted', reviewer: 'Ada', notes: 'Check grouping' }.to_json
    expect(last_response.status).to eq(409)
    expect(proposal.refresh.status).to eq('pending')
    expect(ReviewDecision.count).to eq(0)
  end

  it 'accepts a consistent equivalence and combines its graph nodes' do
    proposal = EquivalenceProposal.create(site_id: site.id, left_id: upper.id, right_id: middle.id, reason: 'Same horizon')
    post '/actions', { action: 'review_equivalence', id: proposal.id, decision: 'accepted', reviewer: 'Ada', notes: 'Continuous contact' }.to_json
    expect(last_response.status).to eq(201)
    expect(proposal.refresh.status).to eq('accepted')
    get '/workspace', site_id: site.id
    expect(body['graph']['groups'].first['contexts']).to eq([upper.id, middle.id])
  end

  it 'rejects a link that becomes cyclic through an accepted equivalence' do
    EquivalenceProposal.create(site_id: site.id, left_id: upper.id, right_id: middle.id, reason: 'Same', status: 'accepted')
    post '/actions', { action: 'link', site_id: site.id, upper_id: upper.id, lower_id: middle.id, notes: 'Contradictory' }.to_json
    expect(last_response.status).to eq(409)
    expect(Link.count).to eq(0)
  end

  it 'records a rejection and forbids a second proposal decision' do
    proposal = EquivalenceProposal.create(site_id: site.id, left_id: upper.id, right_id: middle.id, reason: 'Similar')
    post '/actions', { action: 'review_equivalence', id: proposal.id, decision: 'rejected', reviewer: 'Ada', notes: 'Insufficient evidence' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'review_equivalence', id: proposal.id, decision: 'accepted', reviewer: 'Ada', notes: 'Changed opinion' }.to_json
    expect(last_response.status).to eq(409)
    expect(ReviewDecision.count).to eq(1)
  end

  it 'rejects cross-site stratigraphic links' do
    other = Site.create(name: 'Other', description: 'Separate excavation')
    post '/actions', { action: 'link', site_id: other.id, upper_id: upper.id, lower_id: middle.id, notes: 'Wrong site' }.to_json
    expect(last_response.status).to eq(400)
    expect(Link.count).to eq(0)
  end

  it 'rolls back a find whose initial location is outside its trench' do
    post '/actions',
         { action: 'record_find', site_id: site.id, context_id: upper.id, name: 'Sherd', material: 'Clay', description: 'Rim',
           asset_key: 'ceramic-fragment', x: 99, y: 20, depth: 1, reason: 'Recovery' }.to_json
    expect(last_response.status).to eq(400)
    expect(Find.count).to eq(0)
    expect(FindLocation.count).to eq(0)
  end

  it 'appends find provenance and preserves the first recovery' do
    find = Find.create(site_id: site.id, name: 'Pin', material: 'Bronze', description: 'Bent pin')
    FindLocation.create(find_id: find.id, context_id: upper.id, x: 20, y: 20, depth: 0.2, reason: 'Recovery')
    post '/actions', { action: 'relocate_find', id: find.id, version: 1, context_id: middle.id, x: 21, y: 22, depth: 0.7, reason: 'Corrected field label' }.to_json
    expect(last_response.status).to eq(201)
    expect(FindLocation.order(:id).select_map(:context_id)).to eq([upper.id, middle.id])
    expect(find.refresh.version).to eq(2)
  end

  it 'protects historic find coordinates when resizing a trench' do
    find = Find.create(site_id: site.id, name: 'Pin', material: 'Bronze', description: 'Bent pin')
    FindLocation.create(find_id: find.id, context_id: upper.id, x: 35, y: 35, depth: 0.2, reason: 'Recovery')
    patch "/trenches/#{trench.id}", { width: 10, version: 1 }.to_json
    expect(last_response.status).to eq(400)
    expect(trench.refresh.width).to eq(30)
  end

  it 'attaches a local photograph with provenance to a context' do
    post '/actions', { action: 'attach_photo', context_id: upper.id, asset_key: 'section-wall', caption: 'North section', credit: 'Demo plate' }.to_json
    expect(last_response.status).to eq(201)
    expect(Photograph.first.context_id).to eq(upper.id)
  end

  it 'rejects unregistered photograph paths' do
    post '/actions', { action: 'attach_photo', context_id: upper.id, asset_key: '../../private', caption: 'Invalid', credit: 'Demo' }.to_json
    expect(last_response.status).to eq(400)
    expect(Photograph.count).to eq(0)
  end

  it 'freezes an interpretation and archives its accepted evidence' do
    upper
    data = FieldRecord.evidence(site.id)
    post '/actions', { action: 'interpret', site_id: site.id, title: 'First reading', narrative: 'A cover deposit', fingerprint: FieldRecord.fingerprint(data) }.to_json
    expect(last_response.status).to eq(201)
    interpretation = body['record']
    post '/actions', { action: 'review_interpretation', id: interpretation['id'], decision: 'accepted', reviewer: 'Ada', notes: 'Matches field record' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'archive', id: interpretation['id'] }.to_json
    expect(last_response.status).to eq(201)
    original = ArchiveSnapshot.first.manifest
    patch "/contexts/#{upper.id}", { description: 'Revised observation', version: 1, reason: 'New section' }.to_json
    expect(last_response.status).to eq(200)
    expect(ArchiveSnapshot.first.manifest).to eq(original)
    expect(JSON.parse(Interpretation.first.evidence)['contexts'].first['description']).to eq('Loose silt')
  end

  it 'rejects interpretation creation from a stale displayed workspace' do
    upper
    fingerprint = FieldRecord.fingerprint(FieldRecord.evidence(site.id))
    upper.update(description: 'Changed')
    post '/actions', { action: 'interpret', site_id: site.id, title: 'Stale', narrative: 'Reading', fingerprint: fingerprint }.to_json
    expect(last_response.status).to eq(409)
    expect(Interpretation.count).to eq(0)
  end

  it 'blocks archival when reviewed field evidence has changed' do
    upper
    record = Workflow.interpret(site_id: site.id, title: 'First', narrative: 'Reading', fingerprint: FieldRecord.fingerprint(FieldRecord.evidence(site.id)))
    Workflow.review_interpretation(id: record[:id], decision: 'accepted', reviewer: 'Ada', notes: 'Checked')
    upper.update(description: 'Changed')
    post '/actions', { action: 'archive', id: record[:id] }.to_json
    expect(last_response.status).to eq(409)
    expect(ArchiveSnapshot.count).to eq(0)
  end

  it 'requires review before archival' do
    upper
    record = Workflow.interpret(site_id: site.id, title: 'First', narrative: 'Reading', fingerprint: FieldRecord.fingerprint(FieldRecord.evidence(site.id)))
    post '/actions', { action: 'archive', id: record[:id] }.to_json
    expect(last_response.status).to eq(409)
    expect(ArchiveSnapshot.count).to eq(0)
  end

  it 'rejects direct writes to frozen interpretations' do
    upper
    record = Workflow.interpret(site_id: site.id, title: 'First', narrative: 'Reading', fingerprint: FieldRecord.fingerprint(FieldRecord.evidence(site.id)))
    patch "/interpretations/#{record[:id]}", { narrative: 'Rewrite' }.to_json
    expect(last_response.status).to eq(405)
    expect(Interpretation.first.narrative).to eq('Reading')
  end

  it 'paginates history without losing its total' do
    upper
    middle
    lower
    get '/contexts', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(body['total']).to eq(3)
    expect(body['records'].map { |row| row['id'] }).to eq([middle.id])
  end
end
