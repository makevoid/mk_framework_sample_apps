# frozen_string_literal: true

require_relative '../spec_helper'

describe 'Local image uploads' do
  include Rack::Test::Methods
  let(:app) { Rack::Builder.parse_file(File.join(SampleApp18::ROOT, 'config.ru')) }
  let(:png) { Base64.strict_decode64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Wl6yUQAAAAASUVORK5CYII=') }

  before do
    DB[:uploads].delete
    header 'CONTENT_TYPE', 'application/json'
    Auth.instance_variable_set(:@attempts, {})
    password_hash = Auth.hash_password('upload123456')
    DB[:users].insert_conflict(target: :email).insert(name: 'Uploader', email: 'upload@test.test', password_hash: password_hash, role: 'member', created_at: Time.now.utc)
    post('/sessions', { email: 'upload@test.test', password: 'upload123456' }.to_json)
    expect(last_response.status).to eq(200), last_response.body
  end

  it 'stores PNG bytes once and serves the same local image' do
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(png)}" }.to_json)
    expect(last_response.status).to eq(201)
    expect(DB[:uploads].count).to eq(1)
    row = DB[:uploads].first
    expect(row[:user_id]).to eq(DB[:users][email: 'upload@test.test'][:id])
    expect(row[:data].to_s.b).to eq(png)
    get(JSON.parse(last_response.body).fetch('image_url'))
    expect(last_response.status).to eq(200)
    expect(last_response.body.b).to eq(png)
    expect(last_response.headers).to include('content-type' => 'image/png', 'x-content-type-options' => 'nosniff')
  end

  it 'rejects bytes that do not match the declared image type without storing them' do
    post('/uploads', { data: "data:image/jpeg;base64,#{Base64.strict_encode64(png)}" }.to_json)
    expect(last_response.status).to eq(400)
    expect(DB[:uploads].count).to eq(0)
  end

  it 'rejects malformed base64 without storing an upload' do
    post('/uploads', { data: 'data:image/png;base64,AAAA=' }.to_json)
    expect(last_response.status).to eq(400)
    expect(DB[:uploads].count).to eq(0)
  end

  it 'rejects images larger than five million bytes' do
    bytes = png + 'x' * (5_000_001 - png.bytesize)
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(bytes)}" }.to_json)
    expect(last_response.status).to eq(400)
    expect(DB[:uploads].count).to eq(0)
  end

  it 'requires an active session to upload' do
    delete('/sessions/current', {}.to_json)
    expect(last_response.status).to eq(200)
    post('/uploads', { data: "data:image/png;base64,#{Base64.strict_encode64(png)}" }.to_json)
    expect(last_response.status).to eq(401)
    expect(DB[:uploads].count).to eq(0)
  end
end
