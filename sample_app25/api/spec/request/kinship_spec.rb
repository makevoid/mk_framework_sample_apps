# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Kinship evidence and identities' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def body = JSON.parse(last_response.body)
  let(:tree) { ResearchTree.create(name: 'River family', description: 'Fictional research') }
  let(:parent) { Person.create(tree_id: tree.id, display_name: 'Elin Vale', biography: 'Possible parent', birth_earliest: 1820, birth_latest: 1825) }
  let(:child) { Person.create(tree_id: tree.id, display_name: 'Mira Vale', biography: 'Possible child', birth_earliest: 1850, birth_latest: 1854) }
  let(:duplicate) { Person.create(tree_id: tree.id, display_name: 'E. Vale', biography: 'Possible duplicate') }
  let(:source) { Source.create(tree_id: tree.id, title: 'Parish register', reference: 'REG/01', kind: 'register', notes: 'Manually transcribed') }
  let(:excerpt) { Excerpt.create(source_id: source.id, locator: 'Page 7', text: 'Mira, daughter of Elin') }
  let(:claim) { RelationshipClaim.create(tree_id: tree.id, parent_id: parent.id, child_id: child.id, argument: 'The register identifies a parent') }
  before { header 'CONTENT_TYPE', 'application/json' }

  def support(record)
    ClaimEvidence.create(claim_id: record.id, excerpt_id: excerpt.id, stance: 'supports', notes: 'Compare the names')
  end

  def merge_fixture
    proposal = Identity.propose(tree_id: tree.id, source_id: duplicate.id, target_id: parent.id, reason: 'Same initials and place')
    Identity.merge(id: proposal[:id], reviewer: 'Researcher', notes: 'Reviewed original records')
  end

  it 'boots with no implicit people or research trees' do
    get '/atlas'
    expect(last_response.status).to eq(200)
    expect(body).to eq('trees' => [], 'tree' => nil)
  end

  it 'creates a person with uncertain birth bounds' do
    post '/people', { tree_id: tree.id, display_name: 'Mira', biography: 'Fictional', birth_earliest: 1850, birth_latest: 1854 }.to_json
    expect(last_response.status).to eq(201)
    expect(body).to include('birth_earliest' => 1850, 'birth_latest' => 1854)
    expect(Person.count).to eq(1)
  end

  it 'rejects inverted date bounds without creating a person' do
    post '/people', { tree_id: tree.id, display_name: 'Mira', biography: 'Fictional', birth_earliest: 1860, birth_latest: 1854 }.to_json
    expect(last_response.status).to eq(400)
    expect(Person.count).to eq(0)
  end

  it 'clears an uncertain date through PATCH without inventing an exact year' do
    patch "/people/#{parent.id}", { birth_earliest: nil, birth_latest: nil, version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(parent.refresh.birth_earliest).to be_nil
    expect(parent.birth_latest).to be_nil
  end

  it 'updates with PUT and rejects a malformed subsequent body' do
    put "/people/#{parent.id}", { biography: 'Updated research', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    put "/people/#{parent.id}", '[]'
    expect(last_response.status).to eq(400)
    expect(parent.refresh.biography).to eq('Updated research')
  end

  it 'retains legacy POST updates' do
    post "/people/#{parent.id}", { biography: 'Legacy correction', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(parent.refresh.biography).to eq('Legacy correction')
  end

  it 'rejects stale writes without losing the saved research' do
    patch "/people/#{parent.id}", { biography: 'Stale update', version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(parent.refresh.biography).to eq('Possible parent')
  end

  it 'deletes an unused person with DELETE' do
    delete "/people/#{duplicate.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(Person.count).to eq(0)
  end

  it 'protects people named in relationship evidence' do
    claim
    delete "/people/#{parent.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Person.count).to eq(2)
  end

  it 'keeps competing parent claims as separate unresolved hypotheses' do
    claim
    post '/actions', { action: 'claim', tree_id: tree.id, parent_id: duplicate.id, child_id: child.id, argument: 'A conflicting record' }.to_json
    expect(last_response.status).to eq(201)
    expect(RelationshipClaim.count).to eq(2)
    expect(RelationshipClaim.select_map(:status)).to eq(['proposed', 'proposed'])
  end

  it 'requires supporting evidence before acceptance' do
    fingerprint = Evidence.fingerprint(Evidence.bundle(claim.id))
    post '/actions', { action: 'review', id: claim.id, decision: 'accepted', reviewer: 'Ada', notes: 'No source', fingerprint: fingerprint }.to_json
    expect(last_response.status).to eq(409)
    expect(ReviewDecision.count).to eq(0)
  end

  it 'accepts an evidenced claim and freezes the reviewed source text' do
    support(claim)
    fingerprint = Evidence.fingerprint(Evidence.bundle(claim.id))
    post '/actions', { action: 'review', id: claim.id, decision: 'accepted', reviewer: 'Ada', notes: 'Compared register', fingerprint: fingerprint }.to_json
    expect(last_response.status).to eq(201)
    expect(claim.refresh.status).to eq('accepted')
    expect(JSON.parse(ReviewDecision.first.evidence)['evidence'].first['excerpt']['text']).to eq('Mira, daughter of Elin')
  end

  it 'marks an accepted review stale after its source excerpt changes' do
    support(claim)
    Workflow.review(id: claim.id, decision: 'accepted', reviewer: 'Ada', notes: 'Checked', fingerprint: Evidence.fingerprint(Evidence.bundle(claim.id)))
    patch "/excerpts/#{excerpt.id}", { text: 'A corrected transcription', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    get '/atlas', tree_id: tree.id
    expect(body['states'][claim.id.to_s]['stale']).to eq(true)
    expect(ReviewDecision.first.evidence).to include('Mira, daughter of Elin')
  end

  it 'rejects review of a changed displayed excerpt' do
    support(claim)
    fingerprint = Evidence.fingerprint(Evidence.bundle(claim.id))
    excerpt.update(text: 'Changed evidence')
    post '/actions', { action: 'review', id: claim.id, decision: 'accepted', reviewer: 'Ada', notes: 'Stale form', fingerprint: fingerprint }.to_json
    expect(last_response.status).to eq(409)
    expect(ReviewDecision.count).to eq(0)
  end

  it 'rejects a direct ancestry cycle while retaining the first accepted relationship' do
    claim.update(status: 'accepted')
    reverse = RelationshipClaim.create(tree_id: tree.id, parent_id: child.id, child_id: parent.id, argument: 'Conflicting reverse relationship')
    parent.update(birth_earliest: nil, birth_latest: nil)
    support(reverse)
    post '/actions',
         { action: 'review', id: reverse.id, decision: 'accepted', reviewer: 'Ada', notes: 'Cycle attempt', fingerprint: Evidence.fingerprint(Evidence.bundle(reverse.id)) }.to_json
    expect(last_response.status).to eq(409)
    expect(body.to_s).to include('cycle')
    expect(reverse.refresh.status).to eq('proposed')
  end

  it 'explains possible parent age with a range instead of an invented exact date' do
    get '/atlas', tree_id: claim.tree_id
    dates = body['states'][claim.id.to_s]['dates']
    expect(dates).to include('minimum_age' => 25, 'maximum_age' => 34, 'uncertain' => true)
  end

  it 'rejects sources from a different research tree' do
    other = ResearchTree.create(name: 'Other family', description: 'Separate research')
    source.update(tree_id: other.id)
    post '/actions', { action: 'attach_evidence', claim_id: claim.id, excerpt_id: excerpt.id, stance: 'supports', notes: 'Cross-tree' }.to_json
    expect(last_response.status).to eq(400)
    expect(ClaimEvidence.count).to eq(0)
  end

  it 'merges duplicate identities without erasing original identifiers or names' do
    Name.create(person_id: duplicate.id, text: 'E. Vale', kind: 'register', notes: 'Original spelling')
    proposal = Identity.propose(tree_id: tree.id, source_id: duplicate.id, target_id: parent.id, reason: 'Same person')
    post '/actions', { action: 'merge', id: proposal[:id], reviewer: 'Ada', notes: 'Matched original sources' }.to_json
    expect(last_response.status).to eq(201)
    expect(duplicate.refresh.merged_into_id).to eq(parent.id)
    expect(Name.first.person_id).to eq(duplicate.id)
    expect(Person.count).to eq(2)
    expect(MergeEvent.first.before_state).to include('E. Vale')
  end

  it 'rejects an identity merge that collapses a parent into its descendant' do
    claim.update(status: 'accepted')
    proposal = Identity.propose(tree_id: tree.id, source_id: parent.id, target_id: child.id, reason: 'Bad match')
    post '/actions', { action: 'merge', id: proposal[:id], reviewer: 'Ada', notes: 'Cycle attempt' }.to_json
    expect(last_response.status).to eq(409)
    expect(parent.refresh.merged_into_id).to be_nil
    expect(MergeEvent.count).to eq(0)
  end

  it 'undoes a merge safely before dependent research' do
    event = merge_fixture
    post '/actions', { action: 'undo_merge', id: event[:id], reason: 'Two distinct people after review' }.to_json
    expect(last_response.status).to eq(201)
    expect(duplicate.refresh.merged_into_id).to be_nil
    expect(MergeEvent.first.undo_reason).to eq('Two distinct people after review')
    expect(MergeEvent.first.undone_at).not_to be_nil
  end

  it 'blocks undo after an alias receives a later name record' do
    event = merge_fixture
    post '/actions', { action: 'add_name', person_id: duplicate.id, text: 'Elin V.', kind: 'census', notes: 'Dependent research' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'undo_merge', id: event[:id], reason: 'Unsafe undo' }.to_json
    expect(last_response.status).to eq(409)
    expect(duplicate.refresh.merged_into_id).to eq(parent.id)
  end

  it 'allows safe undo after unrelated research elsewhere in the same tree' do
    event = merge_fixture
    post '/people', { tree_id: tree.id, display_name: 'Unrelated person', biography: 'Independent research' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'undo_merge', id: event[:id], reason: 'No dependent edits' }.to_json
    expect(last_response.status).to eq(201)
    expect(duplicate.refresh.merged_into_id).to be_nil
  end

  it 'blocks undo after a linked source is corrected' do
    support(claim)
    event = merge_fixture
    patch "/sources/#{source.id}", { notes: 'New dependent source finding', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'undo_merge', id: event[:id], reason: 'Unsafe undo' }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'rejects merge proposals whose identity research has changed' do
    proposal = Identity.propose(tree_id: tree.id, source_id: duplicate.id, target_id: parent.id, reason: 'Initial hypothesis')
    Workflow.add_name(person_id: parent.id, text: 'Eleanor', kind: 'alias', notes: 'Later evidence')
    post '/actions', { action: 'merge', id: proposal[:id], reviewer: 'Ada', notes: 'Old proposal' }.to_json
    expect(last_response.status).to eq(409)
    expect(MergeEvent.count).to eq(0)
  end

  it 'preserves a tree snapshot after a later identity undo' do
    event = merge_fixture
    data = Atlas.record(tree.id)
    post '/actions', { action: 'snapshot', tree_id: tree.id, title: 'Research checkpoint', notes: 'Before further work', fingerprint: Evidence.fingerprint(data) }.to_json
    expect(last_response.status).to eq(201)
    saved = TreeSnapshot.first.manifest
    post '/actions', { action: 'undo_merge', id: event[:id], reason: 'Distinct identities' }.to_json
    expect(last_response.status).to eq(201)
    expect(TreeSnapshot.first.manifest).to eq(saved)
  end

  it 'rejects direct edits to frozen review decisions' do
    support(claim)
    Workflow.review(id: claim.id, decision: 'accepted', reviewer: 'Ada', notes: 'Reviewed', fingerprint: Evidence.fingerprint(Evidence.bundle(claim.id)))
    patch "/review_decisions/#{ReviewDecision.first.id}", { notes: 'Rewrite' }.to_json
    expect(last_response.status).to eq(405)
    expect(ReviewDecision.first.notes).to eq('Reviewed')
  end

  it 'paginates person records' do
    parent
    child
    get '/people', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(body['records'].map { |record| record['id'] }).to eq([child.id])
    expect(body['total']).to eq(2)
  end
end
