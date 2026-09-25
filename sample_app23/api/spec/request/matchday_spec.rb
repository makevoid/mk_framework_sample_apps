# frozen_string_literal: true

require_relative '../spec_helper'
require_relative '../../db/seeds'

describe 'Matchday league operations' do
  include Rack::Test::Methods
  def app = App.app
  def json = JSON.parse(last_response.body)
  before { header 'CONTENT_TYPE', 'application/json' }
  let(:seed) { Seeds.run }
  let(:league) { Stage.where(kind: 'league').first }
  let(:competition) { Competition.first }
  def clear_season
    DB[:activity_events].delete
    DB[:disputes].delete
    DB[:result_decisions].delete
    DB[:result_submissions].delete
    DB[:lineup_entries].delete
    DB[:fixtures].delete
    DB[:stages].update(status: 'draft', version: 0)
    DB[:competitions].update(status: 'planning', version: 0)
  end
  def completed_league
    Seeds.run
    DB[:result_submissions].update(status: 'confirmed')
    DB[:disputes].update(status: 'resolved')
    DB[:fixtures].where(status: 'scheduled').each do |fixture|
      ResultSubmission.create(competition_id: fixture[:competition_id], fixture_id: fixture[:id], home_score: 1, away_score: 0, winner_team_id: fixture[:home_team_id], submitted_by: 'Test official', status: 'confirmed')
      DB[:fixtures].where(id: fixture[:id]).update(status: 'completed')
    end
    DB[:competitions].update(tie_order: JSON.generate(DB[:teams].order(:id).select_map(:id)))
  end

  it 'boots an empty workspace without creating or seeding any records' do
    get '/matchday'
    expect(last_response.status).to eq(200)
    expect(json['competition']).to be_nil
    expect(Competition.count).to eq(0)
  end

  it 'creates a competition and its two stages transactionally' do
    post '/competitions', { name: 'Cup rehearsal', season: '2027', win_points: 3, draw_points: 1 }.to_json
    expect(last_response.status).to eq(201)
    expect(json['name']).to eq('Cup rehearsal')
    expect(Stage.order(:id).select_map(:kind)).to eq(['league', 'knockout'])
  end

  it 'rejects invalid scoring rules without leaving orphan stages' do
    post '/competitions', { name: 'Invalid', season: '2027', win_points: 2, draw_points: 3 }.to_json
    expect(last_response.status).to eq(422)
    expect(Competition.count).to eq(0)
    expect(Stage.count).to eq(0)
  end

  it 'updates a planning team with PATCH and rejects a stale version' do
    seed; clear_season
    team = Team.first
    patch "/teams/#{team.id}", { name: 'Northbank Athletic', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(team.refresh.name).to eq('Northbank Athletic')
    patch "/teams/#{team.id}", { name: 'Stale name', version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(team.refresh.name).to eq('Northbank Athletic')
  end

  it 'updates a planning team with PUT' do
    seed; clear_season
    team = Team.first
    put "/teams/#{team.id}", { name: 'Put Athletic', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(team.refresh.name).to eq('Put Athletic')
    put "/teams/#{team.id}", '[]'
    expect(last_response.status).to eq(400)
    expect(team.refresh.name).to eq('Put Athletic')
  end

  it 'retains the legacy POST update route' do
    seed; clear_season
    team = Team.first
    post "/teams/#{team.id}", { name: 'Legacy Athletic', version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(team.refresh.name).to eq('Legacy Athletic')
  end

  it 'deletes an unused venue through DELETE' do
    seed
    venue = Venue.create(competition_id: competition.id, name: 'Unused ground')
    delete "/venues/#{venue.id}", { version: 0 }.to_json
    expect(last_response.status).to eq(200)
    expect(Venue[venue.id]).to be_nil
  end

  it 'protects a ground that has fixture history' do
    seed
    delete "/venues/#{Venue.first.id}", { version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(Venue.count).to eq(4)
  end

  it 'paginates and searches the actual club collection' do
    seed
    get '/teams', limit: 2, offset: 2
    expect(last_response.status).to eq(200)
    expect(json['records'].length).to eq(2)
    expect(json['total']).to eq(8)
    get '/teams', q: 'Northbank'
    expect(json['records'].map { |t| t['code'] }).to eq(['NTH'])
  end

  it 'rejects cross-competition roster registration' do
    seed; clear_season
    other = Competition.create(name: 'Another league', season: '2027')
    player = Player.create(competition_id: other.id, name: 'Away player')
    post '/memberships', { competition_id: competition.id, team_id: Team.first.id, player_id: player.id, shirt_number: 22 }.to_json
    expect(last_response.status).to eq(409)
    expect(Membership.where(player_id: player.id).count).to eq(0)
  end

  it 'rejects duplicate player registration and duplicate shirts' do
    seed; clear_season
    member = Membership.first
    post '/memberships', { competition_id: competition.id, team_id: Team.last.id, player_id: member.player_id, shirt_number: 22 }.to_json
    expect(last_response.status).to eq(409)
    expect(Membership.where(player_id: member.player_id).count).to eq(1)
  end

  it 'locks roster edits and player deletion after the stage starts' do
    seed
    member = Membership.first
    patch "/memberships/#{member.id}", { shirt_number: 25, version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(member.refresh.shirt_number).to eq(1)
    delete "/players/#{member.player_id}", { version: 0 }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'generates all 28 unique pairings deterministically and refuses regeneration' do
    seed; clear_season
    post '/actions', { action: 'generate', id: league.id, version: 0, starts_at: '2026-10-04T14:00:00Z' }.to_json
    expect(last_response.status).to eq(201)
    expect(Fixture.count).to eq(28)
    expect(Fixture.all.map { |f| [f.home_team_id, f.away_team_id].sort }.uniq.length).to eq(28)
    expect(Fixture.where(round: 1).count).to eq(4)
    post '/actions', { action: 'generate', id: league.id, version: 1, starts_at: '2026-10-04T14:00:00Z' }.to_json
    expect(last_response.status).to eq(409)
    expect(Fixture.count).to eq(28)
  end

  it 'rejects venue overlaps atomically at publication and publishes after rescheduling' do
    seed; clear_season
    Operations.generate(id: league.id, version: 0, starts_at: '2026-10-04T14:00:00Z')
    first, second = Fixture.order(:id).limit(2).all
    second.update(venue_id: first.venue_id)
    post '/actions', { action: 'publish', id: league.id, version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Fixture.where(status: 'scheduled').count).to eq(0)
    post '/actions', { action: 'reschedule', id: second.id, version: second.version, venue_id: Venue.last.id, starts_at: '2026-10-04T16:00:00Z', ends_at: '2026-10-04T17:30:00Z' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'publish', id: league.id, version: 1 }.to_json
    expect(last_response.status).to eq(201)
    expect(Fixture.where(status: 'scheduled').count).to eq(28)
  end

  it 'rejects overlapping team assignments even on separate grounds' do
    seed; clear_season
    Operations.generate(id: league.id, version: 0, starts_at: '2026-10-04T14:00:00Z')
    first = Fixture.first
    other = Fixture.where(round: 2).where(Sequel.|({ home_team_id: first.home_team_id }, { away_team_id: first.home_team_id })).first
    other.update(starts_at: first.starts_at, ends_at: first.ends_at, venue_id: Venue.last.id)
    post '/actions', { action: 'publish', id: league.id, version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(last_response.body).to include('Team overlaps')
  end

  it 'rejects fixtures outside venue availability' do
    seed; clear_season
    Operations.generate(id: league.id, version: 0, starts_at: '2028-10-04T14:00:00Z')
    post '/actions', { action: 'publish', id: league.id, version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(last_response.body).to include('Outside venue availability')
  end

  it 'requires eligible lineups for kickoff and freezes them afterwards' do
    seed
    fixture = Fixture.where(status: 'scheduled').first
    post '/actions', { action: 'kickoff', id: fixture.id, version: fixture.version }.to_json
    expect(last_response.status).to eq(409)
    home = Membership.where(team_id: fixture.home_team_id).first
    away = Membership.where(team_id: fixture.away_team_id).first
    post '/actions', { action: 'add_lineup', id: fixture.id, version: fixture.version, membership_id: home.id }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'add_lineup', id: fixture.id, version: fixture.refresh.version, membership_id: away.id }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'kickoff', id: fixture.id, version: fixture.refresh.version }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'remove_lineup', id: fixture.id, version: fixture.refresh.version, membership_id: home.id }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'rejects a lineup player from a third club' do
    seed
    fixture = Fixture.where(status: 'scheduled').first
    other = Membership.exclude(team_id: [fixture.home_team_id, fixture.away_team_id]).first
    post '/actions', { action: 'add_lineup', id: fixture.id, version: fixture.version, membership_id: other.id }.to_json
    expect(last_response.status).to eq(409)
    expect(LineupEntry.where(fixture_id: fixture.id).count).to eq(0)
  end

  it 'excludes disputed scores from standings and blocks advancement' do
    seed
    get '/matchday'
    expect(last_response.status).to eq(200)
    expect(json['standings'].sum { |row| row['played'] }).to eq(48)
    post '/actions', { action: 'advance', id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z' }.to_json
    expect(last_response.status).to eq(409)
    expect(BracketSlot.count).to eq(0)
  end

  it 'confirms a disputed result once and records its decision' do
    seed
    result = ResultSubmission.where(status: 'disputed').first
    post '/actions', { action: 'confirm_result', id: result.id, version: result.version, reviewer: 'Secretary', reason: 'Signed card checked.' }.to_json
    expect(last_response.status).to eq(201)
    expect(result.refresh.status).to eq('confirmed')
    expect(Dispute.first.status).to eq('resolved')
    expect(Standings.rows(competition.id).sum { |row| row[:played] }).to eq(50)
    post '/actions', { action: 'confirm_result', id: result.id, version: result.version, reviewer: 'Secretary', reason: 'Repeated.' }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'corrects scores atomically while preserving original submissions' do
    seed
    fixture = Fixture.first
    original = Standings.latest(fixture.id)
    post '/actions', { action: 'correct_result', id: fixture.id, version: fixture.version, home_score: 0, away_score: 7, reviewer: 'Secretary', reason: 'Away goals omitted.' }.to_json
    expect(last_response.status).to eq(201)
    expect(ResultSubmission[original[:id]].status).to eq('superseded')
    expect(ResultSubmission[original[:id]].home_score).to eq(original[:home_score])
    expect(Standings.confirmed(fixture.id)[:away_score]).to eq(7)
    get "/dossiers/#{fixture.id}"
    expect(json['results'].length).to eq(2)
    expect(json['decisions'].last['reason']).to eq('Away goals omitted.')
  end

  it 'rolls back a correction with missing decision evidence' do
    seed
    fixture = Fixture.first; original = Standings.latest(fixture.id)
    post '/actions', { action: 'correct_result', id: fixture.id, version: fixture.version, home_score: 0, away_score: 7, reviewer: 'Secretary', reason: '' }.to_json
    expect(last_response.status).to eq(400)
    expect(Standings.latest(fixture.id)).to eq(original)
  end

  it 'requires a manual decision for otherwise unresolved seeding ties' do
    completed_league
    DB[:result_submissions].update(home_score: 0, away_score: 0)
    DB[:competitions].update(tie_order: '[]')
    post '/actions', { action: 'advance', id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z' }.to_json
    expect(last_response.status).to eq(409)
    expect(last_response.body).to include('ranking tie')
    post '/actions', { action: 'tie_break', id: competition.id, version: competition.version, team_order: Team.order(:id).select_map(:id).join(','), reviewer: 'Committee', reason: 'Recorded drawing of lots.' }.to_json
    expect(last_response.status).to eq(201)
    post '/actions', { action: 'advance', id: competition.id, version: competition.refresh.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z' }.to_json
    expect(last_response.status).to eq(201)
    expect(BracketSlot.count).to eq(2)
  end

  it 'invalidates unstarted bracket games when a confirmed league result is disputed' do
    completed_league
    Operations.advance(id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z')
    previous_ids = BracketSlot.select_map(:fixture_id)
    result = ResultSubmission.first
    post '/actions', { action: 'dispute', id: result.id, version: result.version, reason: 'Check the equaliser.' }.to_json
    expect(last_response.status).to eq(201)
    expect(BracketSlot.count).to eq(0)
    expect(Fixture.where(id: previous_ids).select_map(:status)).to eq(['void', 'void'])
  end

  it 'holds a correction for explicit review when downstream play has started' do
    completed_league
    Operations.advance(id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z')
    semi = Fixture[BracketSlot.first.fixture_id]; semi.update(status: 'started')
    original_home = semi.home_team_id; fixture = Fixture.first; original = Standings.confirmed(fixture.id)
    post '/actions', { action: 'correct_result', id: fixture.id, version: fixture.version, home_score: 0, away_score: 9, reviewer: 'Secretary', reason: 'Late evidence received.' }.to_json
    expect(last_response.status).to eq(201)
    expect(competition.refresh.status).to eq('review')
    expect(Standings.confirmed(fixture.id)).to eq(original)
    expect(semi.refresh.home_team_id).to eq(original_home)
    review = CompetitionReview.first
    post '/actions', { action: 'approve_review', id: review.id, version: review.version, reviewer: 'Committee', reason: 'Restart dependent knockout games after review.' }.to_json
    expect(last_response.status).to eq(201)
    expect(semi.refresh.status).to eq('void')
    expect(Standings.confirmed(fixture.id)[:away_score]).to eq(9)
    expect(BracketSlot.count).to eq(0)
    expect(review.refresh.status).to eq('approved')
  end

  it 'preserves knockout participants when a competition review is rejected' do
    completed_league
    Operations.advance(id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z')
    semi = Fixture[BracketSlot.first.fixture_id]; semi.update(status: 'started')
    fixture = Fixture.first; original = Standings.confirmed(fixture.id)
    Operations.correct_result(id: fixture.id, version: fixture.version, home_score: 0, away_score: 9, reviewer: 'Secretary', reason: 'Late evidence.')
    review = CompetitionReview.first
    post '/actions', { action: 'reject_review', id: review.id, version: review.version, reviewer: 'Committee', reason: 'Evidence does not support changing the result.' }.to_json
    expect(last_response.status).to eq(201)
    expect(competition.refresh.status).to eq('active')
    expect(Standings.confirmed(fixture.id)).to eq(original)
    expect(semi.refresh.status).to eq('started')
    expect(BracketSlot.count).to eq(2)
  end

  it 'advances semifinal winners once and requires a shootout winner for drawn knockout scores' do
    completed_league
    Operations.advance(id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z')
    semis = BracketSlot.order(:position).all.map { |slot| Fixture[slot.fixture_id] }
    semis.each { |match| match.update(status: 'started') }
    semi = semis.first
    post '/actions', { action: 'submit_result', id: semi.id, version: semi.version, home_score: 2, away_score: 2, submitted_by: 'Referee' }.to_json
    expect(last_response.status).to eq(400)
    post '/actions', { action: 'submit_result', id: semi.id, version: semi.version, home_score: 2, away_score: 2, winner_team_id: semi.away_team_id, submitted_by: 'Referee' }.to_json
    expect(last_response.status).to eq(201)
    result = Standings.latest(semi.id)
    Operations.confirm_result(id: result[:id], version: result[:version], reviewer: 'Secretary', reason: 'Shootout recorded.')
    other = semis.last
    result = Operations.submit_result(id: other.id, version: other.version, home_score: 3, away_score: 0, submitted_by: 'Referee')
    Operations.confirm_result(id: result[:id], version: result[:version], reviewer: 'Secretary', reason: 'Confirmed.')
    post '/actions', { action: 'advance', id: competition.id, version: competition.refresh.version, venue_id: Venue.first.id, starts_at: '2026-10-04T14:00:00Z' }.to_json
    expect(last_response.status).to eq(201)
    final = Fixture[BracketSlot.where(round: 2).first.fixture_id]
    expect([final.home_team_id, final.away_team_id]).to eq([semi.away_team_id, other.home_team_id])
    post '/actions', { action: 'advance', id: competition.id, version: competition.refresh.version, venue_id: Venue.first.id, starts_at: '2026-10-11T14:00:00Z' }.to_json
    expect(last_response.status).to eq(409)
    expect(BracketSlot.count).to eq(3)
  end
  it 'accepts the competition selector query as a typed URL integer' do
    seed
    get '/matchday', competition_id: competition.id.to_s
    expect(last_response.status).to eq(200)
    expect(json['competition']['id']).to eq(competition.id)
    get '/teams', competition_id: competition.id.to_s
    expect(last_response.status).to eq(200)
    expect(json['total']).to eq(8)
  end

  it 'rejects a knockout round scheduled before its qualifying league has finished' do
    completed_league
    post '/actions', { action: 'advance', id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-08-01T14:00:00Z' }.to_json
    expect(last_response.status).to eq(409)
    expect(last_response.body).to include('preceding-round')
    expect(BracketSlot.count).to eq(0)
    expect(Fixture.count).to eq(28)
  end

  it 'keeps voided knockout result history read-only' do
    completed_league
    Operations.advance(id: competition.id, version: competition.version, venue_id: Venue.first.id, starts_at: '2026-09-27T14:00:00Z')
    semi = Fixture[BracketSlot.first.fixture_id]
    semi.update(status: 'void')
    result = ResultSubmission.create(competition_id: competition.id, fixture_id: semi.id, home_score: 1, away_score: 0, submitted_by: 'Referee', status: 'confirmed')
    post '/actions', { action: 'dispute', id: result.id, version: result.version, reason: 'Attempt to alter old history.' }.to_json
    expect(last_response.status).to eq(409)
    expect(result.refresh.status).to eq('confirmed')
  end

end
