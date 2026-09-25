# frozen_string_literal: true

require_relative '../spec_helper'
RSpec.describe 'Playtest prototype and session evidence' do
  include Rack::Test::Methods
  def app = Rack::Builder.parse_file(File.join(ROOT, 'config.ru'))
  def body = JSON.parse(last_response.body)
  let(:game) { Game.create(name: 'Afterglow', description: 'Fictional card game') }
  let(:rule) { RulesetRevision.create(game_id: game.id, title: 'First rules', text: 'Record lantern points.', scoring_label: 'Lanterns', score_min: 0, score_max: 50) }
  let(:definition) { ComponentDefinition.create(game_id: game.id, name: 'Mosskeeper', kind: 'card') }
  let(:revision) { ComponentRevision.create(definition_id: definition.id, title: 'First card', text: 'Keep a light.', asset_key: 'mosskeeper') }
  let(:prototype) { Manifest.freeze(game_id: game.id, ruleset_revision_id: rule.id, title: 'P01', components: [{ revision_id: revision.id, quantity: 6 }].to_json) }
  let(:scenario) do
    Scenario.create(game_id: game.id, title: 'Two players', description: 'Use six cards.', seat_count: 2, requirements: [{ definition_id: definition.id, quantity: 6 }].to_json)
  end
  let(:question) { TestQuestion.create(game_id: game.id, prompt: 'Was a choice interesting?', required: true) }
  before { header 'CONTENT_TYPE', 'application/json' }

  def session_fixture(prototype_id = prototype[:id])
    question
    SessionFlow.start_session(prototype_id: prototype_id, scenario_id: scenario.id, scenario_version: scenario.version, title: 'First session', names: ['Noor', 'Eli'].to_json)
  end

  def completed_fixture(prototype_id = prototype[:id])
    session = session_fixture(prototype_id)
    seats = Seat.where(session_id: session[:id]).order(:position).all
    SessionFlow.turn(id: session[:id], version: 1, seat_id: seats[0].id, move: 'Keep a light', notes: 'Observed choice.')
    SessionFlow.score(id: session[:id], version: 2, seat_id: seats[0].id, score: 10, notes: 'Final score')
    SessionFlow.score(id: session[:id], version: 3, seat_id: seats[1].id, score: 12, notes: 'Final score')
    SessionFlow.observe(id: session[:id], version: 4, question_id: question.id, text: 'The middle turns were interesting.')
    session
  end

  it 'boots without implicit games or sessions' do
    get '/workbench'
    expect(last_response.status).to eq(200)
    expect(body).to eq('games' => [], 'game' => nil)
  end

  it 'creates a game through the published framework route' do
    post '/games', { name: 'Paper sky', description: 'Fictional prototype' }.to_json
    expect(last_response.status).to eq(201)
    expect(Game.first.name).to eq('Paper sky')
  end

  it 'updates game notes with PATCH' do
    patch "/games/#{game.id}", { description: 'New design question', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(game.refresh.description).to eq('New design question')
  end

  it 'updates with PUT and rejects a malformed body without losing data' do
    put "/games/#{game.id}", { description: 'Revised', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    put "/games/#{game.id}", '[]'
    expect(last_response.status).to eq(400)
    expect(game.refresh.description).to eq('Revised')
  end

  it 'retains legacy POST updates' do
    post "/games/#{game.id}", { description: 'Legacy revision', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(game.refresh.description).to eq('Legacy revision')
  end

  it 'rejects stale edits without changing the game' do
    patch "/games/#{game.id}", { description: 'Stale', version: 0 }.to_json
    expect(last_response.status).to eq(409)
    expect(game.refresh.description).to eq('Fictional card game')
  end

  it 'deletes an unused game with DELETE' do
    delete "/games/#{game.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(200)
    expect(Game.count).to eq(0)
  end

  it 'preserves games with prototype history' do
    prototype
    delete "/games/#{game.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Game.count).to eq(1)
  end

  it 'freezes exact rules and component counts' do
    post '/actions',
         { action: 'freeze_prototype', game_id: game.id, ruleset_revision_id: rule.id, title: 'P01', components: [{ revision_id: revision.id, quantity: 6 }].to_json }.to_json
    expect(last_response.status).to eq(201)
    data = JSON.parse(body['record']['manifest'])
    expect(data['rules']['scoring_label']).to eq('Lanterns')
    expect(data['components'].first['quantity']).to eq(6)
    expect(data['components'].first['revision']['text']).to eq('Keep a light.')
  end

  it 'rejects duplicate definitions through different component revisions' do
    second = ComponentRevision.create(definition_id: definition.id, title: 'Second', text: 'Share a light.')
    post '/actions',
         { action: 'freeze_prototype', game_id: game.id, ruleset_revision_id: rule.id, title: 'Invalid',
           components: [{ revision_id: revision.id, quantity: 3 }, { revision_id: second.id, quantity: 3 }].to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(PrototypeManifest.count).to eq(0)
  end

  it 'rejects rules belonging to another game' do
    other = Game.create(name: 'Other', description: 'Other game')
    post '/actions',
         { action: 'freeze_prototype', game_id: other.id, ruleset_revision_id: rule.id, title: 'Invalid', components: [{ revision_id: revision.id, quantity: 6 }].to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(PrototypeManifest.count).to eq(0)
  end

  it 'rejects a setup needing more cards than the frozen manifest' do
    scenario.update(requirements: [{ definition_id: definition.id, quantity: 7 }].to_json)
    post '/actions',
         { action: 'start_session', prototype_id: prototype[:id], scenario_id: scenario.id, scenario_version: 1, title: 'Too many', names: ['Noor', 'Eli'].to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('this prototype has 6')
    expect(Session.count).to eq(0)
    expect(Seat.count).to eq(0)
  end

  it 'rejects an outdated scenario setup' do
    scenario.update(version: 2)
    post '/actions',
         { action: 'start_session', prototype_id: prototype[:id], scenario_id: scenario.id, scenario_version: 1, title: 'Stale', names: ['Noor', 'Eli'].to_json }.to_json
    expect(last_response.status).to eq(409)
    expect(Session.count).to eq(0)
  end

  it 'requires exactly the declared player count' do
    post '/actions', { action: 'start_session', prototype_id: prototype[:id], scenario_id: scenario.id, scenario_version: 1, title: 'Incomplete', names: ['Noor'].to_json }.to_json
    expect(last_response.status).to eq(400)
    expect(Session.count).to eq(0)
  end

  it 'freezes questions before later edits' do
    question
    post '/actions',
         { action: 'start_session', prototype_id: prototype[:id], scenario_id: scenario.id, scenario_version: 1, title: 'First', names: ['Noor', 'Eli'].to_json }.to_json
    expect(last_response.status).to eq(201)
    question.update(prompt: 'Later question', required: false)
    expect(JSON.parse(Session.first.setup)['questions'].first).to include('prompt' => 'Was a choice interesting?', 'required' => true)
    expect(Seat.count).to eq(2)
  end

  it 'protects an unanswered frozen question from deletion' do
    session_fixture
    delete "/test_questions/#{question.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(TestQuestion.count).to eq(1)
  end

  it 'records ordered turns and rejects stale retries' do
    session = session_fixture
    post '/actions', { action: 'turn', id: session[:id], version: 1, seat_id: Seat.first.id, move: 'Keep a light', notes: 'First choice' }.to_json
    expect(last_response.status).to eq(201)
    expect(body['record']['number']).to eq(1)
    post '/actions', { action: 'turn', id: session[:id], version: 1, seat_id: Seat.first.id, move: 'Keep a light', notes: 'Retry' }.to_json
    expect(last_response.status).to eq(409)
    expect(TurnEvent.count).to eq(1)
  end

  it 'rejects scores outside frozen bounds' do
    session = session_fixture
    post '/actions', { action: 'score', id: session[:id], version: 1, seat_id: Seat.first.id, score: 51, notes: 'Invalid' }.to_json
    expect(last_response.status).to eq(400)
    expect(ScoreEntry.count).to eq(0)
  end

  it 'rejects another sessions seat' do
    session = session_fixture
    other = session_fixture
    post '/actions', { action: 'score', id: session[:id], version: 1, seat_id: Seat.where(session_id: other[:id]).first.id, score: 12, notes: 'Wrong seat' }.to_json
    expect(last_response.status).to eq(400)
    expect(ScoreEntry.count).to eq(0)
  end

  it 'requires at least one turn before closing' do
    session = session_fixture
    post '/actions', { action: 'close', id: session[:id], version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(Session.first.status).to eq('open')
  end

  it 'requires one score per seat before closing' do
    session = session_fixture
    SessionFlow.turn(id: session[:id], version: 1, seat_id: Seat.first.id, move: 'Share', notes: 'Choice')
    post '/actions', { action: 'close', id: session[:id], version: 2 }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('every seat')
  end

  it 'requires all frozen mandatory observations before closing' do
    session = completed_fixture
    Observation.where(session_id: session[:id]).delete
    post '/actions', { action: 'close', id: session[:id], version: 5 }.to_json
    expect(last_response.status).to eq(409)
    expect(body['error']).to include('required frozen test question')
    expect(Session.first.closure).to be_nil
  end

  it 'closes complete sessions and rejects repeat closure' do
    session = completed_fixture
    post '/actions', { action: 'close', id: session[:id], version: 5 }.to_json
    expect(last_response.status).to eq(201)
    expect(body['record']['status']).to eq('closed')
    expect(JSON.parse(Session.first.closure)['scores'].map { |s| s['value'] }).to eq([10, 12])
    post '/actions', { action: 'close', id: session[:id], version: 6 }.to_json
    expect(last_response.status).to eq(409)
  end

  it 'appends a score correction without changing closure or original score' do
    session = completed_fixture
    SessionFlow.close(id: session[:id], version: 5)
    original = Session.first.closure
    post '/actions',
         { action: 'amend', id: session[:id], version: 6, kind: 'score', record_id: ScoreEntry.first.id, value: '15', reason: 'Arithmetic correction', author: 'Designer' }.to_json
    expect(last_response.status).to eq(201)
    expect(ScoreEntry.first.value).to eq(10)
    expect(Session.first.closure).to eq(original)
    get '/workbench', game_id: game.id
    expect(body['comparisons'].first['totals']).to eq([27])
    expect(body['records'][session[:id].to_s]['scores'].first['amendments'].length).to eq(1)
  end

  it 'rejects noninteger score amendments' do
    session = completed_fixture
    post '/actions', { action: 'amend', id: session[:id], version: 5, kind: 'score', record_id: ScoreEntry.first.id, value: '12.5', reason: 'Invalid', author: 'Designer' }.to_json
    expect(last_response.status).to eq(400)
    expect(SessionAmendment.count).to eq(0)
  end

  it 'rejects amendment targets from another session' do
    session = completed_fixture
    other = completed_fixture
    original_id = Observation.where(session_id: other[:id]).first.id
    post '/actions',
         { action: 'amend', id: session[:id], version: 5, kind: 'observation', record_id: original_id, value: 'Wrong session', reason: 'Invalid',
           author: 'Designer' }.to_json
    expect(last_response.status).to eq(400)
    expect(SessionAmendment.count).to eq(0)
  end

  it 'separates changed scoring rules and discloses sample sizes' do
    first = completed_fixture
    SessionFlow.close(id: first[:id], version: 5)
    second_rule = RulesetRevision.create(game_id: game.id, title: 'New scoring', text: 'Double lanterns', scoring_label: 'Glow', score_min: 0, score_max: 100)
    second_prototype = Manifest.freeze(game_id: game.id, ruleset_revision_id: second_rule.id, title: 'P02', components: [{ revision_id: revision.id, quantity: 6 }].to_json)
    second = completed_fixture(second_prototype[:id])
    SessionFlow.close(id: second[:id], version: 5)
    get '/workbench', game_id: game.id
    expect(last_response.status).to eq(200)
    expect(body['comparisons'].map { |c| c['sample_size'] }).to eq([1, 1])
    expect(body['comparisons'].map { |c| c['rules']['scoring_label'] }).to eq(['Lanterns', 'Glow'])
    expect(JSON.parse(PrototypeManifest[prototype[:id]].manifest)['rules']['text']).to eq('Record lantern points.')
  end

  it 'separates different frozen scenario versions' do
    first = completed_fixture
    SessionFlow.close(id: first[:id], version: 5)
    scenario.update(description: 'A different setup question')
    second = completed_fixture
    SessionFlow.close(id: second[:id], version: 5)
    get '/workbench', game_id: game.id
    expect(body['comparisons'].length).to eq(2)
    expect(body['comparisons'].map { |c| c['sample_size'] }).to eq([1, 1])
  end

  it 'exposes no destructive route for frozen rules' do
    delete "/ruleset_revisions/#{rule.id}", {}.to_json
    expect(last_response.status).to eq(405)
    expect(RulesetRevision.count).to eq(1)
  end

  it 'paginates lists with a total' do
    game
    Game.create(name: 'Other', description: 'Other game')
    get '/games', limit: 1, offset: 1
    expect(last_response.status).to eq(200)
    expect(body['records'].length).to eq(1)
    expect(body['total']).to eq(2)
  end

  it 'protects an unillustrated component required by a scenario' do
    scenario
    delete "/component_definitions/#{definition.id}", { version: 1 }.to_json
    expect(last_response.status).to eq(409)
    expect(ComponentDefinition.count).to eq(1)
  end

  it 'retains frozen component names after renaming a definition' do
    prototype
    patch "/component_definitions/#{definition.id}", { name: 'New identity label', version: 1 }.to_json
    expect(last_response.status).to eq(200)
    get "/prototype_manifests/#{prototype[:id]}"
    expect(JSON.parse(body['record']['manifest'])['components'].first['definition']['name']).to eq('Mosskeeper')
  end
end
