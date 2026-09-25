# frozen_string_literal: true

require_relative '../spec_helper'
COMMON_GROUND_TEST_PASSWORD = 'testcommons123'
COMMON_GROUND_TEST_HASH = Auth.hash_password(COMMON_GROUND_TEST_PASSWORD)

RSpec.describe 'Common Ground voting and allocation' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def body = JSON.parse(last_response.body)
  let(:facilitator) { ParticipantAccount.create(name: 'Facilitator', email: 'facilitator@test.example', role: 'facilitator', password_hash: COMMON_GROUND_TEST_HASH) }
  let(:member) { ParticipantAccount.create(name: 'Neighbor', email: 'member@test.example', password_hash: COMMON_GROUND_TEST_HASH) }
  let(:round) { Round.create(name: 'Willow Quarter', description: 'Fictional budget', budget_cents: 10_000) }
  let(:garden) { project('Garden', 6000) }
  let(:library) { project('Library', 7000) }
  let(:cycle) { project('Cycle bench', 3000) }
  before { header 'CONTENT_TYPE', 'application/json' }

  def project(title, cents)
    record = ProjectProposal.create(round_id: round.id, title: title, description: 'Fictional project', category: 'Community')
    CostRevision.create(project_id: record.id, amount_cents: cents, notes: 'Manual estimate')
    EligibilityDecision.create(project_id: record.id, decision: 'eligible', reason: 'Within scope')
    record
  end

  def sign_in(account)
    token = SecureRandom.hex(20)
    AuthSession.create(account_id: account.id, token_digest: Auth.digest(token), expires_at: Time.now.utc + 3600)
    set_cookie("#{Auth::COOKIE}=#{token}")
  end

  def open_round
    Voting.open({ id: round.id, version: round.refresh.version, tie_order: [library.id, garden.id, cycle.id].to_json }, facilitator.values)
  end

  def submitted_fixture
    open_round
    Voting.save_draft({ id: round.id, version: 0, choices: [garden.id, library.id, cycle.id].to_json }, member.values)
    Voting.submit({ id: round.id, version: 1 }, member.values)
  end

  def counted_fixture
    submitted_fixture
    Voting.close({ id: round.id, version: round.refresh.version }, facilitator.values)
    Counting.run(id: round.id, version: round.refresh.version)
  end

  it 'hides draft rounds from an anonymous viewer' do
    round
    get '/board'
    expect(last_response.status).to eq(200)
    expect(body).to eq('user' => nil, 'rounds' => [], 'round' => nil)
  end

  it 'signs in with an expiring HTTP-only local cookie' do
    member
    post '/sessions', { email: 'member@test.example', password: COMMON_GROUND_TEST_PASSWORD }.to_json
    expect(last_response.status).to eq(200)
    expect(body['user']['name']).to eq('Neighbor')
    expect(last_response.headers['set-cookie'].to_s.downcase).to include('httponly', 'samesite=strict')
    expect(body['user']).not_to have_key('password_hash')
  end

  it 'rejects incorrect credentials' do
    member
    post '/sessions', { email: 'member@test.example', password: 'incorrect-password' }.to_json
    expect(last_response.status).to eq(401)
    expect(AuthSession.count).to eq(0)
  end

  it 'registers only participant accounts' do
    post '/accounts', { name: 'New neighbor', email: 'new@test.example', password: COMMON_GROUND_TEST_PASSWORD, role: 'facilitator' }.to_json
    expect(last_response.status).to eq(400)
    expect(ParticipantAccount.count).to eq(0)
  end

  it 'requires facilitator access for budget changes' do
    sign_in(member)
    post '/rounds', { name: 'Unauthorized', description: 'Not allowed', budget_cents: 10_000 }.to_json
    expect(last_response.status).to eq(403)
    expect(Round.count).to eq(0)
  end

  it 'creates a budget in exact integer cents' do
    sign_in(facilitator)
    post '/rounds', { name: 'Small budget', description: 'Fictional', budget_cents: 10_001 }.to_json
    expect(last_response.status).to eq(201)
    expect(Round.first.budget_cents).to eq(10_001)
  end

  it 'rejects fractional cents without creating a round' do
    sign_in(facilitator)
    post '/rounds', { name: 'Invalid', description: 'Fictional', budget_cents: 100.5 }.to_json
    expect(last_response.status).to eq(400)
    expect(Round.count).to eq(0)
  end

  it 'updates draft notes with PATCH' do
    sign_in(facilitator)
    patch "/rounds/#{round.id}", { description: 'Updated scope', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(round.refresh.description).to eq('Updated scope')
  end

  it 'updates with PUT and preserves data after malformed input' do
    sign_in(facilitator)
    put "/rounds/#{round.id}", { description: 'Revised scope', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    put "/rounds/#{round.id}", '[]'
    expect(last_response.status).to eq(400)
    expect(round.refresh.description).to eq('Revised scope')
  end

  it 'retains legacy POST updates' do
    sign_in(facilitator)
    post "/rounds/#{round.id}", { description: 'Legacy scope', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(round.refresh.description).to eq('Legacy scope')
  end

  it 'rejects stale round edits' do
    sign_in(facilitator)
    patch "/rounds/#{round.id}", { budget_cents: 20_000, version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(round.refresh.budget_cents).to eq(10_000)
  end

  it 'deletes an unused draft round' do
    sign_in(facilitator)
    delete "/rounds/#{round.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(Round.count).to eq(0)
  end

  it 'requires eligibility review for every proposal before opening' do
    garden
    EligibilityDecision.where(project_id: garden.id).delete
    sign_in(facilitator)
    post '/actions', { action: 'open', id: round.id, version: 1, tie_order: [garden.id].to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(RuleSnapshot.count).to eq(0)
    expect(round.refresh.status).to eq('draft')
  end

  it 'freezes budget, latest costs and tie order when voting opens' do
    sign_in(facilitator)
    post '/actions', { action: 'open', id: round.id, version: 1, tie_order: [library.id, garden.id, cycle.id].to_json }.to_json
    expect(last_response.status).to eq(201)
    data = JSON.parse(RuleSnapshot.first.manifest)
    expect(data['budget_cents']).to eq(10_000)
    expect(data['tie_order']).to eq([library.id, garden.id, cycle.id])
    expect(data['projects'].map { |p| p['cost']['amount_cents'] }).to eq([7000, 6000, 3000])
  end

  it 'rejects an incomplete frozen tie order' do
    garden
    library
    sign_in(facilitator)
    post '/actions', { action: 'open', id: round.id, version: 1, tie_order: [garden.id].to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(RuleSnapshot.count).to eq(0)
  end

  it 'rejects late cost changes without rewriting frozen values' do
    open_round
    sign_in(facilitator)
    post '/cost_revisions', { project_id: library.id, amount_cents: 1000, notes: 'Too late' }.to_json
    expect(last_response.status).to eq(409)
    expect(CostRevision.where(project_id: library.id).count).to eq(1)
  end

  it 'rejects budget changes after voting opens' do
    open_round
    sign_in(facilitator)
    patch "/rounds/#{round.id}", { budget_cents: 20_000, version: round.refresh.version }.to_json
    expect(last_response.status).to eq(409)
    expect(round.refresh.budget_cents).to eq(10_000)
  end

  it 'saves a ballot draft only for the authenticated participant' do
    open_round
    sign_in(member)
    post '/actions', { action: 'save_draft', id: round.id, version: 0, choices: [garden.id].to_json, account_id: facilitator.id }.to_json
    expect(last_response.status).to eq(201)
    expect(BallotDraft.first.account_id).to eq(member.id)
  end

  it 'rejects duplicate project choices' do
    open_round
    sign_in(member)
    post '/actions', { action: 'save_draft', id: round.id, version: 0, choices: [garden.id, garden.id].to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(BallotDraft.count).to eq(0)
  end

  it 'rejects choices outside the frozen eligible list' do
    excluded = project('Not eligible', 100)
    EligibilityDecision.create(project_id: excluded.id, decision: 'ineligible', reason: 'Outside scope')
    open_round
    sign_in(member)
    post '/actions', { action: 'save_draft', id: round.id, version: 0, choices: [excluded.id].to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(BallotDraft.count).to eq(0)
  end

  it 'submits exactly one immutable ballot per account and round' do
    open_round
    sign_in(member)
    post '/actions', { action: 'save_draft', id: round.id, version: 0, choices: [garden.id, cycle.id].to_json }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'submit', id: round.id, version: 1 }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'submit', id: round.id, version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(SubmittedBallot.count).to eq(1)
    expect(BallotChoice.count).to eq(2)
  end

  it 'permits a deliberate empty approval ballot' do
    open_round
    sign_in(member)
    post '/actions', { action: 'save_draft', id: round.id, version: 0, choices: '[]' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'submit', id: round.id, version: 1 }.to_json
    expect(last_response.status).to eq(201)
    expect(SubmittedBallot.count).to eq(1)
    expect(BallotChoice.count).to eq(0)
  end

  it 'does not expose another participants ballot or email in the board' do
    open_round
    Voting.save_draft({ id: round.id, version: 0, choices: [garden.id].to_json }, member.values)
    other = ParticipantAccount.create(name: 'Other', email: 'other@test.example', password_hash: COMMON_GROUND_TEST_HASH)
    sign_in(other)
    get '/board', round_id: round.id
    expect(last_response.status).to eq(200)
    expect(body['draft']).to be_nil
    expect(body).not_to have_key('ballots')
    expect(last_response.body).not_to include('member@test.example')
  end

  it 'rejects late ballots after voting closes' do
    open_round
    Voting.close({ id: round.id, version: round.refresh.version }, facilitator.values)
    sign_in(member)
    post '/actions', { action: 'save_draft', id: round.id, version: 0, choices: [garden.id].to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(BallotDraft.count).to eq(0)
  end

  it 'uses the frozen tie order and skips an expensive project while a smaller one fits' do
    count = counted_fixture
    sign_in(facilitator)
    get '/board', round_id: round.id
    expect(last_response.status).to eq(200)
    allocations = body['allocations'].select { |entry| entry['count_id'] == count[:id] }
    expect(allocations.map do |entry|
      [entry['project_id'], entry['funded'], entry['after_cents']]
    end).to eq([[library.id, true, 3000], [garden.id, false, 3000], [cycle.id, true, 0]])
  end

  it 'recounts unchanged ballots to identical allocations and fingerprint' do
    first = counted_fixture
    sign_in(facilitator)
    post '/actions', { action: 'count', id: round.id, version: round.refresh.version }.to_json
    expect(last_response.status).to eq(201)
    expect(body['record']['fingerprint']).to eq(first[:fingerprint])
    first_rows = AllocationEntry.where(count_id: first[:id]).order(:rank).select_map([:project_id, :funded, :after_cents])
    second_rows = AllocationEntry.where(count_id: body['record']['id']).order(:rank).select_map([:project_id, :funded, :after_cents])
    expect(second_rows).to eq(first_rows)
  end

  it 'publishes an atomic result without private account or ballot data' do
    count = counted_fixture
    sign_in(facilitator)
    post '/actions', { action: 'publish', id: round.id, version: round.refresh.version, count_id: count[:id], title: 'First result', reason: 'Reviewed the frozen count.' }.to_json
    expect(last_response.status).to eq(201)
    sign_in(member)
    get "/count_runs/#{count[:id]}"
    expect(body['record']).not_to have_key('inputs')
    get '/result_snapshots'
    expect(body['records'].first['manifest']).not_to include('account_id', 'member@test.example')
  end

  it 'rejects stale publication after a counting correction' do
    count = counted_fixture
    Voting.review_ballot({ id: round.id, version: round.refresh.version, ballot_id: SubmittedBallot.first.id, decision: 'excluded', reason: 'Fictional duplicate-account review' },
                         facilitator.values)
    sign_in(facilitator)
    post '/actions', { action: 'publish', id: round.id, version: round.refresh.version, count_id: count[:id], title: 'Stale', reason: 'Needs recount' }.to_json
    expect(last_response.status).to eq(409)
    expect(ResultSnapshot.count).to eq(0)
  end

  it 'creates a superseding result while retaining original ballots and publication' do
    count = counted_fixture
    first = Counting.publish(id: round.id, version: round.refresh.version, count_id: count[:id], title: 'Original result', reason: 'First reviewed count')
    Voting.review_ballot(
      { id: round.id, version: round.refresh.version, ballot_id: SubmittedBallot.first.id, decision: 'excluded',
        reason: 'Recorded simulated eligibility correction' }, facilitator.values
    )
    revised = Counting.run(id: round.id, version: round.refresh.version)
    sign_in(facilitator)
    post '/actions',
         { action: 'publish', id: round.id, version: round.refresh.version, count_id: revised[:id], title: 'Corrected result',
           reason: 'Supersedes the first count after a documented ballot review.' }.to_json
    expect(last_response.status).to eq(201)
    expect(body['record']['supersedes_id']).to eq(first[:id])
    expect(ResultSnapshot[first[:id]].manifest).to eq(first[:manifest])
    expect(SubmittedBallot.count).to eq(1)
    expect(BallotChoice.count).to eq(3)
  end

  it 'prevents participants from excluding ballots' do
    counted_fixture
    sign_in(member)
    post '/actions',
         { action: 'review_ballot', id: round.id, version: round.refresh.version, ballot_id: SubmittedBallot.first.id, decision: 'excluded', reason: 'Unauthorized' }.to_json
    expect(last_response.status).to eq(403)
    expect(BallotDecision.count).to eq(0)
  end

  it 'hides unpublished counts from participants' do
    count = counted_fixture
    sign_in(member)
    get "/count_runs/#{count[:id]}"
    expect(last_response.status).to eq(404)
    get '/allocation_entries'
    expect(body['total']).to eq(0)
  end

  it 'paginates visible rounds without including private drafts' do
    open_round
    Round.create(name: 'Private draft', description: 'Not open', budget_cents: 1000)
    get '/rounds', limit: 1, offset: 0
    expect(last_response.status).to eq(200)
    expect(body['records'].length).to eq(1)
    expect(body['total']).to eq(1)
  end
end
