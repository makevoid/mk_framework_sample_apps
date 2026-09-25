# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Pantry Table workflows' do
  def json = JSON.parse(last_response.body)

  def login(email='owner@test.test')
    post('/sessions', { email: email, password: password }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    json
  end

  def recipe(values=attrs)
    post('/recipes', values.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['recipe']
  end

  def plan(key, day=monday, servings=4, meal='dinner')
    post('/planned_meals', { recipe_id: key, date: day.to_s, meal: meal, servings: servings }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    json['planned_meal']
  end

  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp15::ROOT, 'config.ru')) }
  let(:db) { DB }
  let(:auth) { Auth }
  let(:password) { 'example123456' }

  before do
    [:planned_meals, :pantry_entries, :steps, :recipe_ingredients, :recipes, :ingredients, :uploads, :sessions, :users].each { |table| db[table].delete }
    auth.instance_variable_set(:@attempts, {})
    encoded = auth.hash_password(password)
    %w[owner other admin].each do |name|
      db[:users].insert(name: name, email: "#{name}@test.test", password_hash: encoded, role: name == 'admin' ? 'admin' : 'member', created_at: Time.now.utc)
    end
    header 'CONTENT_TYPE', 'application/json'
    login
  end

  it 'protects accounts and revokes sessions' do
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
  let(:ingredient) { db[:ingredients].insert(name: 'flour') }
  let(:attrs) do
    { title: 'Simple test loaf', description: 'A loaf for a thoughtful kitchen test.', servings: 4, prep_minutes: 30, image_url: 'orzo', tags: ['vegan'],
      ingredients: [{ ingredient_id: ingredient, quantity: 500, unit: 'g' }], steps: ['Mix the ingredients.', 'Bake until golden.'] }
  end

  let(:monday) { Date.today - ((Date.today.wday + 6) % 7) }

  it 'persists nested recipes atomically, scales portions and protects author edits' do
    row = recipe
    get "/recipes/#{row['id']}", servings: 2
    expect(json['recipe']['ingredients'][0]['scaled_quantity']).to eq(250)
    expect(json['recipe']['steps'].map { |x| x['instruction'] }).to eq(attrs[:steps])
    patch("/recipes/#{row['id']}", attrs.merge(version: 1, ingredients: [{ ingredient_id: ingredient, quantity: -1, unit: 'g' }]).to_json)
    expect(last_response.status).to eq(422), last_response.body
    expect(db[:recipe_ingredients].first[:quantity]).to eq(500)
    put("/recipes/#{row['id']}", attrs.merge(version: 1, steps: attrs[:steps].reverse).to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(json['recipe']['steps'].first['instruction']).to eq('Bake until golden.')
    post("/recipes/#{row['id']}", attrs.merge(version: 1).to_json)
    expect(last_response.status).to eq(409), last_response.body
    login('other@test.test')
    patch("/recipes/#{row['id']}", attrs.merge(version: 2).to_json)
    expect(last_response.status).to eq(403), last_response.body
    delete("/recipes/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(403), last_response.body
    login
    post("/recipes/#{row['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    expect(db[:steps].count).to eq(0)
  end

  it 'consolidates compatible units, scales all meals and subtracts pantry once without consuming it' do
    row = recipe
    plan(row['id'], monday, 2)
    plan(row['id'], monday + 1, 4)
    post('/pantry', { ingredient_id: ingredient, quantity: 0.5, unit: 'kg' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get '/shopping', week: (monday + 3).to_s
    expect(json['week']).to eq(monday.to_s)
    item = json['items'].first
    expect(item.slice('required', 'in_pantry', 'to_buy', 'unit')).to eq({ 'required' => 750.0, 'in_pantry' => 500.0, 'to_buy' => 250.0, 'unit' => 'g' })
    get '/shopping'
    expect(json['items'].first['to_buy']).to eq(250)
    expect(db[:pantry_entries].first[:quantity]).to eq(0.5)
    post('/pantry', { ingredient_id: ingredient, quantity: 2, unit: 'kg' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get '/shopping'
    expect(json['items'].first['to_buy']).to eq(0)
  end

  it 'keeps mass, volume and pieces separate, converting only explicit spoon measures' do
    row = recipe(attrs.merge(ingredients: [{ ingredient_id: ingredient, quantity: 2, unit: 'tbsp' }, { ingredient_id: ingredient, quantity: 1, unit: 'tsp' },
                                           { ingredient_id: ingredient, quantity: 5, unit: 'g' }, { ingredient_id: ingredient, quantity: 2, unit: 'piece' }]))
    plan(row['id'])
    post('/pantry', { ingredient_id: ingredient, quantity: 0.02, unit: 'l' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    get '/shopping'
    items = json['items'].to_h { |x| [x['unit'], x['to_buy']] }
    expect(items).to eq({ 'g' => 5.0, 'ml' => 15.0, 'piece' => 2.0 })
  end

  it 'isolates account pantries, plans and shopping lists, rejects duplicate meal slots and protects referenced recipes' do
    row = recipe
    meal = plan(row['id'])
    post('/pantry', { ingredient_id: ingredient, quantity: 100, unit: 'g' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    stock = json['pantry_entry']
    post('/planned_meals', { recipe_id: row['id'], date: monday.to_s, meal: 'dinner', servings: 2 }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    delete("/recipes/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(409), last_response.body
    login('other@test.test')
    get '/pantry'
    expect(json['pantry']).to eq([])
    get '/planned_meals'
    expect(json['planned_meals']).to eq([])
    get '/shopping'
    expect(json['items']).to eq([])
    delete("/pantry/#{stock['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
    patch("/planned_meals/#{meal['id']}", { recipe_id: row['id'], date: monday.to_s, meal: 'lunch', servings: 2 }.to_json)
    expect(last_response.status).to eq(404), last_response.body
    delete("/planned_meals/#{meal['id']}", {}.to_json)
    expect(last_response.status).to eq(404), last_response.body
  end

  it 'lets owners reschedule and remove plans, stock and unreferenced recipes' do
    row = recipe
    meal = plan(row['id'])
    post('/pantry', { ingredient_id: ingredient, quantity: 100, unit: 'g' }.to_json)
    expect(last_response.status).to eq(201)
    stock = json['pantry_entry']
    login
    put("/planned_meals/#{meal['id']}", { recipe_id: row['id'], date: (monday + 1).to_s, meal: 'lunch', servings: 2 }.to_json)
    expect(last_response.status).to eq(200), last_response.body
    post("/planned_meals/#{meal['id']}/delete", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    delete("/pantry/#{stock['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
    delete("/recipes/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end

  it 'supports ingredient catalog additions, literal filtering and bounded paging' do
    recipe
    post('/ingredients', { name: '  Rolled Oats  ' }.to_json)
    expect(last_response.status).to eq(201), last_response.body
    expect(json['ingredient']['name']).to eq('rolled oats')
    post('/ingredients', { name: 'rolled oats' }.to_json)
    expect(last_response.status).to eq(409), last_response.body
    get '/recipes', q: 'loaf', tag: 'vegan', max_minutes: 30
    expect(json['total']).to eq(1)
    get '/recipes', q: '%'
    expect(json['total']).to eq(0)
    get '/recipes', limit: 1001
    expect(last_response.status).to eq(400)
    get '/recipes', max_minutes: 'bad'
    expect(last_response.status).to eq(400)
  end

  it 'rejects unsupported units without storing a recipe' do
    post('/recipes', attrs.merge(ingredients: [{ ingredient_id: ingredient, quantity: 1, unit: 'cup' }]).to_json)
    expect(last_response.status).to eq(422)
    expect(db[:recipes].count).to eq(0)
  end

  it 'rejects missing ingredients without storing a recipe' do
    post('/recipes', attrs.merge(ingredients: [{ ingredient_id: 99_999, quantity: 1, unit: 'g' }]).to_json)
    expect(last_response.status).to eq(422)
    expect(db[:recipes].count).to eq(0)
  end

  it 'rejects zero servings without storing a recipe' do
    post('/recipes', attrs.merge(servings: 0).to_json)
    expect(last_response.status).to eq(422)
    expect(db[:recipes].count).to eq(0)
  end

  it 'rejects empty preparation steps without storing a recipe' do
    post('/recipes', attrs.merge(steps: []).to_json)
    expect(last_response.status).to eq(422)
    expect(db[:recipes].count).to eq(0)
  end

  it 'rejects unknown tags without storing a recipe' do
    post('/recipes', attrs.merge(tags: ['not-a-tag']).to_json)
    expect(last_response.status).to eq(422)
    expect(db[:recipes].count).to eq(0)
  end

  it 'persists PUT recipe edits while preserving omitted scalar fields' do
    row = recipe
    put("/recipes/#{row['id']}", { version: 1, title: 'Updated loaf', ingredients: attrs[:ingredients], steps: attrs[:steps].reverse }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:recipes][id: row['id']]).to include(title: 'Updated loaf', servings: 4, description: attrs[:description], version: 2)
    get("/recipes/#{row['id']}")
    expect(json['recipe']['steps'].map { |step| step['instruction'] }).to eq(attrs[:steps].reverse)
    expect(json['recipe']['tags']).to eq(['vegan'])
  end

  it 'retains the requirement to supply nested arrays when editing a recipe' do
    row = recipe
    patch("/recipes/#{row['id']}", { version: 1, title: 'Incomplete edit' }.to_json)
    expect(last_response.status).to eq(422)
    expect(db[:recipes][id: row['id']]).to include(title: attrs[:title], version: 1)
    expect(db[:steps].where(recipe_id: row['id']).order(:position).select_map(:instruction)).to eq(attrs[:steps])
  end

  it 'persists a recipe edit through legacy POST and advances the version once' do
    row = recipe
    post("/recipes/#{row['id']}", attrs.merge(version: 1, title: 'Legacy loaf').to_json)
    expect(last_response.status).to eq(200)
    expect(db[:recipes][id: row['id']]).to include(title: 'Legacy loaf', version: 2)
    expect(db[:recipe_ingredients].where(recipe_id: row['id']).count).to eq(1)
  end

  it 'removes a recipe and its nested rows through DELETE' do
    row = recipe
    delete("/recipes/#{row['id']}", {}.to_json)
    expect(last_response.status).to eq(200)
    expect(json['recipe']['id']).to eq(row['id'])
    expect(db[:recipes][id: row['id']]).to be_nil
    expect(db[:recipe_ingredients].count).to eq(0)
    expect(db[:steps].count).to eq(0)
  end

  it 'rolls back a meal move into an occupied slot' do
    row = recipe
    first = plan(row['id'])
    plan(row['id'], monday + 1)
    patch("/planned_meals/#{first['id']}", { recipe_id: row['id'], date: (monday + 1).to_s, meal: 'dinner', servings: 2 }.to_json)
    expect(last_response.status).to eq(409)
    expect(db[:planned_meals][id: first['id']]).to include(date: monday, servings: 4)
    expect(db[:planned_meals].count).to eq(2)
  end

  it 'persists a meal change through legacy POST' do
    row = recipe
    meal = plan(row['id'])
    post("/planned_meals/#{meal['id']}", { recipe_id: row['id'], date: (monday + 1).to_s, meal: 'lunch', servings: 2 }.to_json)
    expect(last_response.status).to eq(200)
    expect(db[:planned_meals][id: meal['id']]).to include(date: monday + 1, meal: 'lunch', servings: 2)
  end

  it 'keeps meal plans and stock private even from administrators' do
    row = recipe
    meal = plan(row['id'])
    post('/pantry', { ingredient_id: ingredient, quantity: 100, unit: 'g' }.to_json)
    expect(last_response.status).to eq(201)
    login('admin@test.test')
    get '/pantry'
    expect(json['pantry']).to eq([])
    get '/planned_meals'
    expect(json['planned_meals']).to eq([])
    get '/shopping'
    expect(json['items']).to eq([])
    delete("/planned_meals/#{meal['id']}", {}.to_json)
    expect(last_response.status).to eq(404)
    expect(db[:planned_meals][id: meal['id']]).not_to be_nil
  end
end
