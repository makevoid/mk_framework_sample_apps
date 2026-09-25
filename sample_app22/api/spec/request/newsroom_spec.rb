# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Edition newsroom' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def payload = JSON.parse(last_response.body)

  before do
    header 'CONTENT_TYPE', 'application/json'
    @edition = Edition.create(name: 'Test issue', issue_number: 1, page_count: 1)
    @slot = PageSlot.create(edition_id: @edition.id, page_number: 1)
    @section = Section.create(name: 'City')
    @pitch = Pitch.create(edition_id: @edition.id, section_id: @section.id, title: 'A public path', angle: 'Reporting the waterfront.', reporter: 'Demo Reporter')
    @story = Story.create(edition_id: @edition.id, section_id: @section.id, pitch_id: @pitch.id, reporter: @pitch.reporter)
    @pitch.update(status: 'commissioned')
    @revision = Revision.create(story_id: @story.id, number: 1, title: @pitch.title, body: 'The proposal opens a public path.')
    @claim = Claim.create(revision_id: @revision.id, text: 'The path is public.')
    @source = Source.create(name: 'Draft proposal', reference: 'Archive A', excerpt: 'The proposal includes public access.')
    ClaimSource.create(claim_id: @claim.id, source_id: @source.id)
  end

  def verified_revision
    Workflow.review_claim(id: @claim.id, version: @claim.version, evidence: JSON.generate(Workflow.evidence(@claim.id)), result: 'verified', reviewer: 'Demo Editor',
                          notes: 'Compared the proposal.')
    @revision.refresh
  end

  def approved_revision
    verified_revision
    Workflow.approve(id: @revision.id, version: @revision.version)
    @revision.refresh
  end

  def published_issue
    approved_revision
    Workflow.assign_page(edition_id: @edition.id, version: @edition.version, revision_id: @revision.id, page_number: 1)
    Workflow.publish(id: @edition.id, version: @edition.refresh.version)
  end

  it 'accepts an issue ID from the browser query string' do
    get '/desk', edition_id: @edition.id.to_s
    expect(last_response.status).to eq(200)
    expect(payload['edition']['id']).to eq(@edition.id)
  end

  it 'creates an issue and its page slots together' do
    post '/editions', { name: 'Second issue', issue_number: 2, page_count: 3 }.to_json
    expect(last_response.status).to eq(201)
    expect(PageSlot.where(edition_id: payload['id']).order(:page_number).select_map(:page_number)).to eq([1, 2, 3])
  end

  it 'rejects an invalid page count without creating an issue or activity' do
    post '/editions', { name: 'Impossible', issue_number: 2, page_count: 99 }.to_json
    expect(last_response.status).to eq(422)
    expect(Edition.count).to eq(1)
    expect(PageSlot.count).to eq(1)
    expect(AuditEvent.count).to eq(0)
  end

  it 'commissions a pitch once and protects it from ordinary edits' do
    pitch = Pitch.create(edition_id: @edition.id, section_id: @section.id, title: 'New story', angle: 'A new angle', reporter: 'Reporter')
    post '/actions', { action: 'commission', id: pitch.id, version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(Revision.where(story_id: payload['record']['id']).count).to eq(1)
    post '/actions', { action: 'commission', id: pitch.id, version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Story.where(pitch_id: pitch.id).count).to eq(1)
    patch "/pitches/#{pitch.id}", { title: 'Rewritten', version: 1 }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'rejects malformed typed values without saving an issue' do
    post '/editions', { name: 'Wrong type', issue_number: 'not a number', page_count: 2 }.to_json
    expect(last_response.status).to eq(400)
    expect(Edition.count).to eq(1)
  end

  it 'creates a fresh revision with unreviewed copied claims while retaining the original' do
    approved_revision
    post '/actions', { action: 'revise', id: @revision.id, version: @revision.version, title: 'Revised headline', body: 'Updated reporting.' }.to_json
    expect(last_response.status).to eq(200)
    expect(@revision.refresh.body).to eq('The proposal opens a public path.')
    fresh = Revision[payload['record']['id']]
    expect(fresh.number).to eq(2)
    expect(fresh.status).to eq('draft')
    expect(Workflow.claim_state(Claim.where(revision_id: fresh.id).first.values)).to eq('unreviewed')
    expect(Finding.where(claim_id: @claim.id).count).to eq(1)
  end

  it 'rejects a stale manuscript save without duplicating revisions' do
    post '/actions', { action: 'revise', id: @revision.id, version: 99, body: 'Lost edit' }.to_json
    expect(last_response.status).to eq(409)
    expect(Revision.count).to eq(1)
  end

  it 'rolls back revision creation when the new body is blank' do
    post '/actions', { action: 'revise', id: @revision.id, version: 0, body: '' }.to_json
    expect(last_response.status).to eq(422)
    expect(Revision.count).to eq(1)
    expect(Claim.count).to eq(1)
    expect(AuditEvent.count).to eq(0)
  end

  it 'requires a verified finding before approval' do
    post '/actions', { action: 'approve', id: @revision.id, version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(@revision.refresh.status).to eq('draft')
  end

  it 'requires a supporting source before recording a finding' do
    ClaimSource.dataset.delete
    post '/actions',
         { action: 'review_claim', id: @claim.id, version: 0, evidence: JSON.generate(Workflow.evidence(@claim.id)), result: 'verified', reviewer: 'Editor',
           notes: 'Checked' }.to_json
    expect(last_response.status).to eq(409)
    expect(Finding.count).to eq(0)
  end

  it 'rejects invalid decisions without advancing the manuscript version' do
    post '/actions',
         { action: 'review_claim', id: @claim.id, version: 0, evidence: JSON.generate(Workflow.evidence(@claim.id)), result: 'maybe', reviewer: 'Editor', notes: 'Unclear' }.to_json
    expect(last_response.status).to eq(422)
    expect(Finding.count).to eq(0)
    expect(@revision.refresh.version).to eq(0)
  end

  it 'retains rejected and verified findings and permits recovery' do
    post '/actions',
         { action: 'review_claim', id: @claim.id, version: 0, evidence: JSON.generate(Workflow.evidence(@claim.id)), result: 'rejected', reviewer: 'Editor',
           notes: 'Needs reporting' }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'approve', id: @revision.id, version: @revision.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    post '/actions',
         { action: 'review_claim', id: @claim.id, version: 0, evidence: JSON.generate(Workflow.evidence(@claim.id)), result: 'verified', reviewer: 'Editor',
           notes: 'Confirmed from the proposal' }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'approve', id: @revision.id, version: @revision.refresh.version }.to_json
    expect(last_response.status).to eq(200)
    expect(Finding.order(:id).select_map(:result)).to eq(['rejected', 'verified'])
  end

  it 'invalidates the finding after claim wording changes' do
    verified_revision
    post '/actions', { action: 'edit_claim', id: @claim.id, version: 0, text: 'A different claim.' }.to_json
    expect(last_response.status).to eq(200)
    get "/dossiers/#{@story.id}"
    expect(payload['claims'].first['state']).to eq('stale')
  end

  it 'blocks placement after source evidence is amended' do
    approved_revision
    patch "/sources/#{@source.id}", { excerpt: 'Access remains undecided.', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    get "/dossiers/#{@story.id}"
    expect(payload['claims'].first['state']).to eq('stale')
    post '/actions', { action: 'assign_page', edition_id: @edition.id, version: 0, revision_id: @revision.id, page_number: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(@slot.refresh.revision_id).to be_nil
  end

  it 'invalidates a finding after another source is linked' do
    verified_revision
    source = Source.create(name: 'Other evidence', excerpt: 'More context')
    post '/actions', { action: 'link_source', id: @claim.id, version: 0, source_id: source.id }.to_json
    expect(last_response.status).to eq(200)
    expect(Workflow.claim_state(@claim.refresh.values)).to eq('stale')
  end

  it 'rejects duplicate links without changing the claim version' do
    post '/actions', { action: 'link_source', id: @claim.id, version: 0, source_id: @source.id }.to_json
    expect(last_response.status).to eq(409)
    expect(@claim.refresh.version).to eq(0)
    expect(ClaimSource.count).to eq(1)
  end

  it 'detaches evidence and requires another review' do
    verified_revision
    post '/actions', { action: 'unlink_source', id: @claim.id, version: 0, source_id: @source.id }.to_json
    expect(last_response.status).to eq(200)
    expect(ClaimSource.count).to eq(0)
    expect(Workflow.claim_state(@claim.refresh.values)).to eq('stale')
  end

  it 'requires image clearance and retains both denied and cleared decisions' do
    verified_revision
    media = MediaAsset.create(revision_id: @revision.id, name: 'Harbor', asset_key: 'harbor-report', credit: 'Illustration')
    post '/actions', { action: 'record_permission', id: media.id, version: 0, decision: 'denied', reviewer: 'Editor', notes: 'Not cleared' }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'approve', id: @revision.id, version: @revision.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    post '/actions', { action: 'record_permission', id: media.id, version: media.refresh.version, decision: 'cleared', reviewer: 'Editor', notes: 'Illustration approved' }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'approve', id: @revision.id, version: @revision.refresh.version }.to_json
    expect(last_response.status).to eq(200)
    expect(Permission.order(:id).select_map(:decision)).to eq(['denied', 'cleared'])
  end

  it 'protects approved claims from mutation' do
    approved_revision
    post '/actions', { action: 'add_claim', revision_id: @revision.id, version: @revision.version, text: 'A late change' }.to_json
    expect(last_response.status).to eq(409)
    expect(Claim.count).to eq(1)
  end

  it 'rejects placing a story into another issue' do
    approved_revision
    other = Edition.create(name: 'Another issue', issue_number: 2, page_count: 1)
    slot = PageSlot.create(edition_id: other.id, page_number: 1)
    post '/actions', { action: 'assign_page', edition_id: other.id, version: 0, revision_id: @revision.id, page_number: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(slot.refresh.revision_id).to be_nil
  end

  it 'rejects publication with an unassigned page' do
    post '/actions', { action: 'publish', id: @edition.id, version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(Snapshot.count).to eq(0)
    expect(@edition.refresh.status).to eq('planning')
  end

  it 'rejects publication of a placed but superseded manuscript' do
    approved_revision
    Workflow.assign_page(edition_id: @edition.id, version: 0, revision_id: @revision.id, page_number: 1)
    Workflow.revise(id: @revision.id, version: @revision.version, body: 'New text')
    post '/actions', { action: 'publish', id: @edition.id, version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    expect(Snapshot.count).to eq(0)
    expect(@slot.refresh.revision_id).to eq(@revision.id)
  end

  it 'seals an issue once and preserves its source text after later edits' do
    original = published_issue
    patch "/sources/#{@source.id}", { excerpt: 'Later reporting', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    get "/snapshots/#{original[:id]}"
    expect(payload['record']['manifest']).to eq(original[:manifest])
    expect(JSON.parse(original[:manifest])['pages'].first['claims'].first['sources'].first['excerpt']).to eq('The proposal includes public access.')
    post '/actions', { action: 'publish', id: @edition.id, version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    expect(Snapshot.count).to eq(1)
  end

  it 'protects published issues and history from ordinary edits' do
    snapshot = published_issue
    patch "/editions/#{@edition.id}", { name: 'Rewrite', version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    patch "/snapshots/#{snapshot[:id]}", { manifest: '{}' }.to_json
    expect(last_response.status).to eq(405)
    delete "/revisions/#{@revision.id}"
    expect(last_response.status).to eq(405)
  end

  it 'publishes a reviewed correction while preserving the original snapshot' do
    original = published_issue
    post '/actions', { action: 'begin_correction', id: original[:id], story_id: @story.id, version: @revision.version,
                       reason: 'Clarified the path', body: 'The path is proposed, not yet open.' }.to_json
    expect(last_response.status).to eq(200)
    correction = Correction[payload['record']['id']]
    fresh = Revision[correction.revision_id]
    claim = Claim.where(revision_id: fresh.id).first
    post '/actions', { action: 'publish_correction', id: correction.id, version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    Workflow.review_claim(id: claim.id, version: claim.version, evidence: JSON.generate(Workflow.evidence(claim.id)), result: 'verified', reviewer: 'Editor',
                          notes: 'Correction checked')
    Workflow.approve(id: fresh.id, version: fresh.refresh.version)
    post '/actions', { action: 'publish_correction', id: correction.id, version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(200)
    expect(Snapshot[original[:id]].manifest).to eq(original[:manifest])
    expect(JSON.parse(payload['record']['manifest'])['pages'].first['revision']['body']).to eq('The path is proposed, not yet open.')
    post '/actions', { action: 'publish_correction', id: correction.id, version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    expect(Snapshot.count).to eq(2)
  end

  it 'rolls back a correction with a blank reason and its cloned claims' do
    original = published_issue
    post '/actions', { action: 'begin_correction', id: original[:id], story_id: @story.id, version: @revision.version, reason: '', body: 'Changed' }.to_json
    expect(last_response.status).to eq(422)
    expect(Revision.count).to eq(1)
    expect(Claim.count).to eq(1)
    expect(Correction.count).to eq(0)
  end

  it 'updates a source with PATCH preserving omitted fields' do
    patch "/sources/#{@source.id}", { name: 'Updated document', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(@source.refresh.name).to eq('Updated document')
    expect(@source.reference).to eq('Archive A')
  end

  it 'updates a source with PUT and rejects a stale second write' do
    put "/sources/#{@source.id}", { name: 'PUT document', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    put "/sources/#{@source.id}", { name: 'Lost update', version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(@source.refresh.name).to eq('PUT document')
  end

  it 'retains legacy POST updates' do
    post "/sources/#{@source.id}", { name: 'Legacy document', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(@source.refresh.name).to eq('Legacy document')
  end

  it 'deletes an unused source with DELETE' do
    source = Source.create(name: 'Unused', excerpt: 'Notes')
    delete "/sources/#{source.id}"
    expect(last_response.status).to eq(200)
    expect(Source[source.id]).to be_nil
  end

  it 'retains legacy POST deletion' do
    source = Source.create(name: 'Unused', excerpt: 'Notes')
    post "/sources/#{source.id}/delete", {}.to_json
    expect(last_response.status).to eq(200)
    expect(Source[source.id]).to be_nil
  end

  it 'protects linked evidence from deletion' do
    delete "/sources/#{@source.id}"
    expect(last_response.status).to eq(409)
    expect(Source[@source.id]).not_to be_nil
  end

  it 'searches before paginating source records' do
    Source.create(name: 'Other', excerpt: 'A second archive note')
    get '/sources', q: 'archive', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(payload['total']).to eq(2)
    expect(payload['records'].first['name']).to eq('Other')
  end

  it 'rejects a review when its displayed source version has changed' do
    viewed_evidence = JSON.generate(Workflow.evidence(@claim.id))
    patch "/sources/#{@source.id}", { excerpt: 'New evidence after the review screen opened', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'review_claim', id: @claim.id, version: 0, evidence: viewed_evidence,
                       result: 'verified', reviewer: 'Editor', notes: 'I read the old source' }.to_json
    expect(last_response.status).to eq(409)
    expect(Finding.count).to eq(0)
    expect(@revision.refresh.version).to eq(0)
  end

  it 'allows a pending correction manuscript to be revised before review' do
    original = published_issue
    correction = Workflow.begin_correction(id: original[:id], story_id: @story.id, version: @revision.version, reason: 'Clarify the proposal')
    previous = Revision[correction[:revision_id]]
    post '/actions', { action: 'revise', id: previous.id, version: previous.version, body: 'A more precise correction.' }.to_json
    expect(last_response.status).to eq(200)
    expect(Correction[correction[:id]].revision_id).to eq(payload['record']['id'])
    expect(previous.refresh.body).to eq(@revision.body)
    expect(Snapshot[original[:id]].manifest).to eq(original[:manifest])
  end

  it 'prevents a second pending correction for the same story' do
    original = published_issue
    Workflow.begin_correction(id: original[:id], story_id: @story.id, version: @revision.version, reason: 'First correction')
    post '/actions', { action: 'begin_correction', id: original[:id], story_id: @story.id, version: 0, reason: 'Second correction' }.to_json
    expect(last_response.status).to eq(409)
    expect(Correction.count).to eq(1)
    expect(Revision.count).to eq(2)
  end

  it 'seals a complete approved issue through the HTTP action' do
    approved_revision
    post '/actions', { action: 'assign_page', edition_id: @edition.id, version: @edition.version, revision_id: @revision.id, page_number: 1 }.to_json
    expect(last_response.status).to eq(200)
    post '/actions', { action: 'publish', id: @edition.id, version: @edition.refresh.version }.to_json
    expect(last_response.status).to eq(200)
    expect(JSON.parse(payload['record']['manifest'])['pages'].first['revision']['id']).to eq(@revision.id)
    expect(@edition.refresh.status).to eq('published')
    expect(Snapshot.count).to eq(1)
  end
end
