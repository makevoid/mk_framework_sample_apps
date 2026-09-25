# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp30::DB, File.join(SampleApp30::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp30
RSpec.configure do |config|
  config.before do
    DB[:atlas_drafts].update(base_snapshot_id: nil)
    MODELS.keys.reverse_each { |table| DB[table].delete }
    DB[:sqlite_sequence].delete
  end
  config.after(:suite) { DB.disconnect }
end
