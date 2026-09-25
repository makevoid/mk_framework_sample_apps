# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Sample 17 complete workflows' do
  def json = JSON.parse(last_response.body)

  def login(name='owner')
    post('/sessions', { email: "#{name}@test.test", password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end

  def group
    post('/groups', { name: 'Shared weekend', description: 'A little break', currency: 'CHF', image_url: 'coast', participants: %w[Alex Jamie Sam] }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['group']
  end

  def people(parent) = db[:participants].where(group_id: parent['id']).order(:id).select_map(:id)

  def expense(parent, overrides={})
    ids = people(parent)
    post("/groups/#{parent['id']}/expenses", { description: 'Shared lunch', date: Date.today.to_s, category: 'food', payer_id: ids[0], amount_cents: 1000,
                                               split_mode: 'equal', participant_ids: ids }.merge(overrides).to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['expense']
  end
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp17::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:shares, :reimbursements, :expenses, :participants, :groups, :uploads, :sessions, :users].each { |table| db[table].delete }
    auth.instance_variable_set(:@attempts, {})
    encoded = auth.hash_password(password)
    %w[owner other third admin].each do |name|
      db[:users].insert(name: name, email: "#{name}@test.test", password_hash: encoded, role: name == 'admin' ? 'admin' : "member", created_at: Time.now.utc)
    end
    header 'CONTENT_TYPE', 'application/json'
    login
  end
  it 'uses private sessions, blocks privilege escalation and supports account creation and logout' do
    expect(json['user']).not_to have_key('password_hash')
    post('/accounts', { name: 'Bad role', email: 'bad@test.test', password: password, role: 'admin' }.to_json)
    expect(last_response.status).to eq(400), last_response.body
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get '/sessions'
    expect(json['user']).to be_nil
    post('/sessions', { email: 'owner@test.test', password: 'wrong' }.to_json)
    expect(last_response.status).to eq(401), last_response.body
    post('/accounts', { name: 'New member', email: 'new@test.test', password: password }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    expect(json['user']['role']).to eq('member')
  end

  it 'splits integer cents deterministically and keeps the balance sum zero' do
    parent = group
    ids = people(parent)
    row = expense(parent, participant_ids: ids.reverse)
    expect(row['shares'].map { |s| s['amount_cents'] }).to eq([334, 333, 333])
    get "/groups/#{parent['id']}"
    expect(json['total_cents']).to eq(1000)
    expect(json['balances'].map { |b| b['balance_cents'] }).to eq([666, -333, -333])
    expect(json['balances'].sum { |b| b['balance_cents'] }).to eq(0)
    expect(json['suggestions'].sum { |s| s['amount_cents'] }).to eq(666)
    expect(json['categories'].find { |x| x['id'] == 'food' }['amount_cents']).to eq(1000)
  end
  it 'preserves pennies even when the total is smaller than the number of participants' do
    parent = group
    row = expense(parent, amount_cents: 1)
    expect(row['shares'].map { |s| s['amount_cents'] }).to eq([1, 0, 0])
    expect(db[:shares].sum(:amount_cents)).to eq(1)
  end
  it 'validates custom shares, saves atomically and recalculates edited and deleted expenses' do
    parent = group
    ids = people(parent)
    row = expense(parent)
    patch("/expenses/#{row['id']}", { version: 1, description: 'Wrong edit', split_mode: 'custom', shares: [{ participant_id: ids[0], amount_cents: 100 }] }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses][id: row['id']][:description]).to eq('Shared lunch')
    expect(db[:shares].sum(:amount_cents)).to eq(1000)
    custom = ids.zip([100, 200, 700]).map { |key, amount| { participant_id: key, amount_cents: amount } }
    put("/expenses/#{row['id']}", { version: 1, split_mode: 'custom', shares: custom }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get "/groups/#{parent['id']}"
    expect(json['balances'].map { |b| b['balance_cents'] }).to eq([900, -200, -700])
    post("/expenses/#{row['id']}", { version: 1, split_mode: 'custom', shares: custom }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post("/expenses/#{row['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get "/groups/#{parent['id']}"
    expect(json['total_cents']).to eq(0)
    expect(json['suggestions']).to eq([])
  end
  it 'applies and reverses manually recorded reimbursements, including overpayment' do
    parent = group
    expense(parent)
    get "/groups/#{parent['id']}"
    suggestions = json['suggestions']
    payments = suggestions.map do |s|
      post("/groups/#{parent['id']}/reimbursements", s.merge(date: Date.today.to_s, note: 'Paid in person').to_json)
      expect(last_response.status).to eq(201), last_response.body
      json['reimbursement']
    end
    get "/groups/#{parent['id']}"
    expect(json['suggestions']).to eq([])
    expect(json['balances'].map { |b| b['balance_cents'] }).to eq([0, 0, 0])
    delete("/reimbursements/#{payments[0]['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get "/groups/#{parent['id']}"
    expect(json['suggestions'].length).to eq(1)
    extra = payments[1].slice('from_id', 'to_id').merge(amount_cents: 100, date: Date.today.to_s)
    post("/groups/#{parent['id']}/reimbursements", extra.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get "/groups/#{parent['id']}"
    expect(json['balances'].sum { |b| b['balance_cents'] }).to eq(0)
  end
  it 'scopes every group, expense, reimbursement and uploaded receipt to its owner' do
    parent = group
    row = expense(parent)
    ids = people(parent)
    post("/groups/#{parent['id']}/reimbursements", { from_id: ids[1], to_id: ids[0], amount_cents: 100, date: Date.today.to_s }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    payment = json['reimbursement']
    login('other')
    get '/groups'
    expect(json['groups']).to eq([])
    get "/groups/#{parent['id']}"
    expect(last_response.status).to eq(404)
    patch("/groups/#{parent['id']}", { version: 1, name: 'Steal' }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/expenses/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/reimbursements/#{payment['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    post("/groups/#{parent['id']}/participants", { name: 'Intruder' }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/participants/#{ids[0]}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/groups/#{parent['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
  end

  it 'does not give administrators access to another owner ledger' do
    parent = group
    login('admin')
    get "/groups/#{parent['id']}"
    expect(last_response.status).to eq(404)
  end
  it 'rejects a payer from another group' do
    parent = group
    ids = people(parent)
    foreign = people(group)[0]
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(payer_id: foreign).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects a split participant from another group' do
    parent = group
    ids = people(parent)
    foreign = people(group)[0]
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(participant_ids: [foreign]).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects duplicate split participants' do
    parent = group
    ids = people(parent)
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(participant_ids: [ids[0], ids[0]]).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects zero expense cents' do
    parent = group
    ids = people(parent)
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(amount_cents: 0).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects negative expense cents' do
    parent = group
    ids = people(parent)
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(amount_cents: -1).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects expenses above the cent limit' do
    parent = group
    ids = people(parent)
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(amount_cents: 100_000_001).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects fractional expense cents' do
    parent = group
    ids = people(parent)
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(amount_cents: 1.5).to_json)
    expect(last_response.status).to eq(400), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'rejects impossible expense dates' do
    parent = group
    ids = people(parent)
    attributes = { description: 'Lunch', date: Date.today.to_s, payer_id: ids[0], amount_cents: 1000, split_mode: 'equal', participant_ids: ids }
    post("/groups/#{parent['id']}/expenses", attributes.merge(date: '2026-02-30').to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:expenses].count).to eq(0)
    expect(db[:shares].count).to eq(0)
  end

  it 'protects currency and participant history while allowing additions and empty group deletion' do
    parent = group
    row = expense(parent)
    ids = people(parent)
    patch("/groups/#{parent['id']}", { version: 1, currency: 'EUR' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/groups/#{parent['id']}", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/participants/#{ids[0]}", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
    post("/groups/#{parent['id']}/participants", { name: 'Robin' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    new_person = json['participant']
    expect(db[:shares].count).to eq(3)
    post("/groups/#{parent['id']}/participants", { name: 'robin' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/participants/#{new_person['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    delete("/expenses/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    patch("/groups/#{parent['id']}", { version: 1, currency: 'EUR' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post("/groups/#{parent['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:groups].count).to eq(0)
  end
  it 'stores real receipt images privately and rejects another account receipt reference' do
    require 'base64'
    bytes = ["\x89PNG\r\n\x1a\n".b, [13].pack('N'), 'IHDR', 'x' * 13].join.b
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(bytes)}" }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    image = json['image_url']
    get image
    expect(last_response.status).to eq(200)
    expect(last_response.body).to eq(bytes)
    parent = group
    expense(parent, receipt_url: image)
    login('other')
    get image
    expect(last_response.status).to eq(404)
    another = group
    ids = people(another)
    post("/groups/#{another['id']}/expenses",
         { description: 'Bad receipt', date: Date.today.to_s, payer_id: ids[0], amount_cents: 100, participant_ids: ids, receipt_url: image }.to_json)
    expect(last_response.status).to eq(422), last_response.body
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    get image
    expect(last_response.status).to eq(401)
  end
  it 'persists partial group PUT edits once and preserves participants and currency' do
    parent = group
    ids = people(parent)
    put("/groups/#{parent['id']}", { version: 1, name: 'Updated trip' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:groups][id: parent['id']]).to include(name: 'Updated trip', version: 2, currency: 'CHF', description: 'A little break')
    expect(people(parent)).to eq(ids)
  end

  it 'persists group edits through legacy POST' do
    parent = group
    post("/groups/#{parent['id']}", { version: 1, name: 'Legacy trip' }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:groups][id: parent['id']]).to include(name: 'Legacy trip', version: 2, currency: 'CHF')
  end

  it 'persists expense edits through legacy POST without duplicating shares' do
    parent = group
    row = expense(parent)
    post("/expenses/#{row['id']}", { version: 1, description: 'Updated lunch', participant_ids: people(parent) }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:expenses][id: row['id']]).to include(description: 'Updated lunch', version: 2, amount_cents: 1000)
    expect(db[:shares].count).to eq(3)
    expect(db[:shares].sum(:amount_cents)).to eq(1000)
  end

  it 'uses the nested URL group when the body names a different group' do
    parent = group
    other = group
    ids = people(parent)
    post("/groups/#{parent['id']}/expenses", { group_id: other['id'], description: 'Lunch', date: Date.today.to_s,
                                               payer_id: ids[0], amount_cents: 100, participant_ids: ids }.to_json)
    expect(last_response.status).to eq(201)
    expect(db[:expenses].first[:group_id]).to eq(parent['id'])
    expect(db[:expenses].where(group_id: other['id']).count).to eq(0)
  end

  it 'does not use an owned body group to bypass a private nested URL parent' do
    private_group = group
    login('other')
    owned_group = group
    post("/groups/#{private_group['id']}/participants", { group_id: owned_group['id'], name: 'Intruder' }.to_json)
    expect(last_response.status).to eq(404)
    expect(db[:participants].where(group_id: private_group['id']).count).to eq(3)
    expect(db[:participants].where(group_id: owned_group['id']).count).to eq(3)
  end

  it 'rolls back a new group when its participant names collide' do
    post('/groups', { name: 'Invalid group', participants: ['Alex', 'alex'] }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:groups].count).to eq(0)
    expect(db[:participants].count).to eq(0)
  end

  it 'deletes an empty group with DELETE and removes its participants' do
    parent = group
    delete("/groups/#{parent['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(json).to eq('deleted' => true)
    expect(db[:groups].count).to eq(0)
    expect(db[:participants].count).to eq(0)
  end

  it 'requires split participants on expense edits and preserves the previous shares on rejection' do
    parent = group
    row = expense(parent)
    shares = db[:shares].all
    patch("/expenses/#{row['id']}", { version: 1, description: 'Incomplete edit' }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:expenses][id: row['id']]).to include(description: 'Shared lunch', version: 1)
    expect(db[:shares].all).to eq(shares)
  end
end
